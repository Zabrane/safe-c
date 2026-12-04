//===- SafeCInferBounds.cpp - bounds annotations inferred on CIR ----------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// The facts half of safec-migrate (clang/utils/safe-c/migrate): build CIR for
// a plain C file (not -fsafe-c: Safe C's errors on unannotated code would stop
// CIR generation) and print what each pointer parameter needs. migrate.ts
// joins the lines of every file, solves them, and edits the source.
//
//   safec-param: <fn> <i> <file>:<line>:<col> <name>
//       where to write parameter i's annotation (each declaration);
//   safec-need: <fn> <i> <n>
//       parameter i is indexed by constants up to n - 1;
//   safec-pass: <fn> <i> <callee> <j>
//       parameter i is passed, unchanged, as the callee's parameter j, so it
//       needs whatever that one needs;
//   safec-defined: <fn>
//       the function's body is in this file; a parameter passed to one that
//       is not defined in the project (memcpy) is left alone, as nothing
//       says how much the callee reads;
//   safec-address-taken: <fn>
//       the function is used as a pointer, so its type must not change;
//   safec-arg: <callee> <j> param <fn> <i> | local | array <n> | other  <loc>
//       what one call passes as the callee's pointer parameter j: a caller's
//       parameter, a local pointer (which carries its own bounds under
//       -fsafe-c), an array of n elements, or anything else. A parameter is
//       annotated only if every call can meet the count.
//
// <fn> is the function's name, or <file>#<name> for a static one. Only a
// parameter that is never reassigned, never has its address taken, and is
// indexed by constants alone gets these lines. Every caller is then checked
// to pass enough elements, so a wrong guess is refused or traps; it never
// makes an access unchecked.
//
//===----------------------------------------------------------------------===//

#include "clang/CIR/FrontendAction/SafeCInferBounds.h"
#include "clang/AST/ASTConsumer.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/Decl.h"
#include "clang/AST/RecursiveASTVisitor.h"
#include "clang/Basic/SourceManager.h"
#include "clang/CIR/CIRGenerator.h"
#include "clang/CIR/Dialect/IR/CIRDialect.h"
#include "clang/CIR/Dialect/Passes.h"
#include "clang/Frontend/CompilerInstance.h"
#include "clang/Frontend/FrontendAction.h"
#include "clang/Frontend/MultiplexConsumer.h"
#include "mlir/Pass/PassManager.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/ADT/StringSet.h"
#include "llvm/Support/raw_ostream.h"
#include <functional>
#include <optional>

using namespace clang;

namespace {

/// The value of an integer constant, through integral casts.
std::optional<int64_t> constantIndex(mlir::Value V) {
  for (unsigned K = 0; K < 4; ++K) {
    if (auto C = V.getDefiningOp<cir::ConstantOp>()) {
      if (auto I = mlir::dyn_cast<cir::IntAttr>(C.getValue()))
        return I.getSInt();
      return std::nullopt;
    }
    auto Cast = V.getDefiningOp<cir::CastOp>();
    if (!Cast || Cast.getKind() != cir::CastKind::integral)
      return std::nullopt;
    V = Cast.getSrc();
  }
  return std::nullopt;
}

/// What one pointer parameter needs: the highest constant index (-1 for
/// none), and the callees it is passed to unchanged.
struct ParamUse {
  int64_t Max = -1;
  SmallVector<std::pair<StringRef, unsigned>, 2> Passes;
};

/// The argument of a call, through bitcasts: is it \p V?
static bool isArg(mlir::Value Operand, mlir::Value V) {
  for (unsigned K = 0; K < 4 && Operand != V; ++K) {
    auto Cast = Operand.getDefiningOp<cir::CastOp>();
    if (!Cast || Cast.getKind() != cir::CastKind::bitcast)
      return false;
    Operand = Cast.getSrc();
  }
  return Operand == V;
}

/// Nothing if parameter \p Arg is reassigned, has its address taken, or is
/// indexed by anything but a non-negative constant.
std::optional<ParamUse> useOf(mlir::BlockArgument Arg) {
  cir::AllocaOp Slot;
  for (mlir::Operation *U : Arg.getUsers()) {
    auto St = mlir::dyn_cast<cir::StoreOp>(U);
    if (!St || St.getValue() != Arg || Slot)
      return std::nullopt;
    Slot = St.getAddr().getDefiningOp<cir::AllocaOp>();
  }
  if (!Slot)
    return std::nullopt;
  ParamUse R;
  for (mlir::Operation *U : Slot->getUsers()) {
    if (auto St = mlir::dyn_cast<cir::StoreOp>(U)) {
      if (St.getValue() != Arg || St.getAddr() != Slot.getResult())
        return std::nullopt; // reassigned, or the slot's address stored
      continue;
    }
    auto Ld = mlir::dyn_cast<cir::LoadOp>(U);
    if (!Ld)
      return std::nullopt; // address taken
    mlir::Value P = Ld.getResult();
    SmallVector<mlir::Operation *, 8> Users(P.getUsers());
    // Through bitcasts (a call's 'const void *' parameter, say).
    for (unsigned K = 0; K < Users.size(); ++K)
      if (auto C = mlir::dyn_cast<cir::CastOp>(Users[K]);
          C && C.getKind() == cir::CastKind::bitcast)
        Users.append(C.getResult().getUsers().begin(),
                     C.getResult().getUsers().end());
    for (mlir::Operation *LU : Users) {
      if (auto PS = mlir::dyn_cast<cir::PtrStrideOp>(LU)) {
        if (PS.getBase() != P)
          return std::nullopt;
        std::optional<int64_t> C = constantIndex(PS.getStride());
        if (!C || *C < 0)
          return std::nullopt;
        // Only an element read or written here: 'p + 1' passed on (to
        // memcpy, say) may be read far past index 1.
        for (mlir::Operation *SU : PS.getResult().getUsers()) {
          auto SL = mlir::dyn_cast<cir::LoadOp>(SU);
          auto SS = mlir::dyn_cast<cir::StoreOp>(SU);
          if (!(SL && SL.getAddr() == PS.getResult()) &&
              !(SS && SS.getAddr() == PS.getResult()))
            return std::nullopt;
        }
        R.Max = std::max(R.Max, *C);
      } else if (auto L2 = mlir::dyn_cast<cir::LoadOp>(LU)) {
        if (L2.getAddr() == P)
          R.Max = std::max<int64_t>(R.Max, 0);
      } else if (auto S2 = mlir::dyn_cast<cir::StoreOp>(LU)) {
        if (S2.getAddr() == P)
          R.Max = std::max<int64_t>(R.Max, 0);
      } else if (auto Call = mlir::dyn_cast<cir::CallOp>(LU)) {
        if (Call.isIndirect() || !Call.getCallee())
          return std::nullopt; // read through a pointer to a function
        unsigned J = 0;
        for (mlir::Value Op : Call.getArgOperands()) {
          if (isArg(Op, P))
            R.Passes.push_back({*Call.getCallee(), J});
          ++J;
        }
      }
      // Other uses (compared, returned) need no count of their own here.
    }
  }
  return R;
}

/// Functions named other than as a call's callee: their address is taken.
struct FunctionRefs : RecursiveASTVisitor<FunctionRefs> {
  llvm::SmallPtrSet<const DeclRefExpr *, 32> Called;
  llvm::StringSet<> Taken;
  bool VisitCallExpr(CallExpr *C) {
    if (auto *R = dyn_cast<DeclRefExpr>(C->getCallee()->IgnoreParenImpCasts()))
      Called.insert(R);
    return true;
  }
  bool VisitDeclRefExpr(DeclRefExpr *R) {
    if (isa<FunctionDecl>(R->getDecl()) && !Called.contains(R))
      Taken.insert(R->getDecl()->getName());
    return true;
  }
};

class Consumer : public ASTConsumer {
  CompilerInstance &CI;
  SmallVector<DeclGroupRef, 64> Groups;
  llvm::StringMap<const FunctionDecl *> ByName;

public:
  explicit Consumer(CompilerInstance &CI) : CI(CI) {}
  bool HandleTopLevelDecl(DeclGroupRef D) override {
    Groups.push_back(D);
    return true;
  }
  void HandleTranslationUnit(ASTContext &Ctx) override;

private:
  /// A function's name across files: a static one is known only in its file.
  std::string key(StringRef Name) {
    const FunctionDecl *FD = ByName.lookup(Name);
    if (!FD || FD->isExternallyVisible())
      return Name.str();
    PresumedLoc PL = CI.getSourceManager().getPresumedLoc(
        FD->getDefinition() ? FD->getDefinition()->getLocation()
                            : FD->getLocation());
    return (Twine(PL.isValid() ? PL.getFilename() : "?") + "#" + Name).str();
  }
  void places(const FunctionDecl *FD, StringRef Key, unsigned Param);
  void arguments(cir::FuncOp F, StringRef Key);
};

/// What a call passes: see 'safec-arg' above.
void Consumer::arguments(cir::FuncOp F, StringRef Key) {
  // The slot each parameter is stored into, by the parameter's position.
  llvm::DenseMap<mlir::Operation *, unsigned> ParamSlot;
  mlir::Block &Entry = F.getBody().front();
  for (unsigned I = 0; I < Entry.getNumArguments(); ++I)
    for (mlir::Operation *U : Entry.getArgument(I).getUsers())
      if (auto St = mlir::dyn_cast<cir::StoreOp>(U))
        if (auto A = St.getAddr().getDefiningOp<cir::AllocaOp>())
          ParamSlot[A] = I;
  auto IsArrayBase = [](mlir::Value V) {
    if (auto A = V.getDefiningOp<cir::AllocaOp>())
      return mlir::isa<cir::ArrayType>(A.getAllocaType());
    return false;
  };
  // A local pointer has the bounds of what is stored into it. It can meet a
  // count only if every value stored is an array (or a place in one) or a
  // fresh allocation; one copied from an unannotated parameter or returned
  // by a call has the bounds of a single element.
  std::function<bool(mlir::Value, unsigned)> Bounded = [&](mlir::Value V,
                                                           unsigned Depth) {
    if (Depth > 3)
      return false;
    if (auto C = V.getDefiningOp<cir::CastOp>()) {
      if (C.getKind() == cir::CastKind::array_to_ptrdecay)
        return true;
      if (C.getKind() == cir::CastKind::bitcast)
        return Bounded(C.getSrc(), Depth + 1);
      return false;
    }
    if (auto PS = V.getDefiningOp<cir::PtrStrideOp>())
      return Bounded(PS.getBase(), Depth + 1);
    if (auto Call = V.getDefiningOp<cir::CallOp>())
      return Call.getCallee() &&
             llvm::is_contained({"malloc", "calloc", "realloc"},
                                Call.getCallee()->str());
    if (auto L = V.getDefiningOp<cir::LoadOp>()) {
      auto A = L.getAddr().getDefiningOp<cir::AllocaOp>();
      if (!A || ParamSlot.count(A))
        return false;
      for (mlir::Operation *U : A->getUsers())
        if (auto St = mlir::dyn_cast<cir::StoreOp>(U);
            St && St.getAddr() == A.getResult() &&
            !Bounded(St.getValue(), Depth + 1))
          return false;
      return true;
    }
    return false;
  };
  F.walk([&](cir::CallOp Call) {
    if (Call.isIndirect() || !Call.getCallee() ||
        !ByName.count(*Call.getCallee()))
      return;
    std::string Callee = key(*Call.getCallee());
    unsigned J = 0;
    for (mlir::Value Op : Call.getArgOperands()) {
      unsigned Pos = J++;
      if (!mlir::isa<cir::PointerType>(Op.getType()))
        continue;
      std::string What = "other";
      mlir::Value V = Op;
      if (auto L = V.getDefiningOp<cir::LoadOp>()) {
        mlir::Operation *Slot = L.getAddr().getDefiningOp();
        if (auto It = ParamSlot.find(Slot); It != ParamSlot.end())
          What = "param " + Key.str() + " " + std::to_string(It->second);
        else if (Slot && mlir::isa<cir::AllocaOp>(Slot) && Bounded(V, 0))
          What = "local";
      } else if (auto C = V.getDefiningOp<cir::CastOp>();
                 C && C.getKind() == cir::CastKind::array_to_ptrdecay) {
        mlir::Type T = C.getSrc().getType();
        if (auto P = mlir::dyn_cast<cir::PointerType>(T))
          if (auto AT = mlir::dyn_cast<cir::ArrayType>(P.getPointee()))
            What = "array " + std::to_string(AT.getSize());
      } else if (auto PS = V.getDefiningOp<cir::PtrStrideOp>()) {
        // An offset into a local array or pointer: it carries bounds.
        mlir::Value B = PS.getBase();
        if (auto C = B.getDefiningOp<cir::CastOp>();
            C && C.getKind() == cir::CastKind::array_to_ptrdecay)
          B = C.getSrc();
        if (IsArrayBase(B) || Bounded(B, 0))
          What = "local";
      }
      mlir::Location Loc = Call.getLoc();
      if (auto Fu = mlir::dyn_cast<mlir::FusedLoc>(Loc); Fu && !Fu.getLocations().empty())
        Loc = Fu.getLocations().front();
      if (auto FL = mlir::dyn_cast<mlir::FileLineColLoc>(Loc))
        llvm::outs() << "safec-arg: " << Callee << " " << Pos << " " << What
                     << " " << FL.getFilename().getValue() << ":"
                     << FL.getLine() << "\n";
      else
        llvm::outs() << "safec-arg: " << Callee << " " << Pos << " " << What
                     << " ?\n";
    }
  });
}

void Consumer::places(const FunctionDecl *FD, StringRef Key, unsigned Param) {
  SourceManager &SM = CI.getSourceManager();
  // Every declaration gets the same annotation: under -fsafe-c they must
  // agree.
  for (const FunctionDecl *D : FD->redecls()) {
    if (Param >= D->getNumParams())
      continue;
    const ParmVarDecl *P = D->getParamDecl(Param);
    SourceLocation L = P->getLocation();
    if (L.isInvalid() || L.isMacroID() || SM.isInSystemHeader(L) ||
        P->getName().empty())
      continue;
    PresumedLoc PL = SM.getPresumedLoc(L);
    llvm::outs() << "safec-param: " << Key << " " << Param << " "
                 << PL.getFilename() << ":" << PL.getLine() << ":"
                 << PL.getColumn() << " " << P->getName() << "\n";
  }
}

void Consumer::HandleTranslationUnit(ASTContext &Ctx) {
  DiagnosticsEngine &Diags = CI.getDiagnostics();
  if (Diags.hasErrorOccurred())
    return;
  llvm::StringMap<const FunctionDecl *> Defs;
  for (DeclGroupRef G : Groups)
    for (Decl *D : G)
      if (auto *FD = dyn_cast<FunctionDecl>(D)) {
        ByName[FD->getName()] = FD;
        if (FD->doesThisDeclarationHaveABody() &&
            !CI.getSourceManager().isInSystemHeader(FD->getLocation()))
          Defs[FD->getName()] = FD;
      }

  CodeGenOptions Opts = CI.getCodeGenOpts();
  Opts.OptimizationLevel = 0;
  Opts.DisableLifetimeMarkers = true;
  cir::CIRGenerator Gen(Diags, &CI.getVirtualFileSystem(), Opts);
  Gen.Initialize(Ctx);
  for (DeclGroupRef G : Groups)
    Gen.HandleTopLevelDecl(G);
  Gen.HandleTranslationUnit(Ctx);
  if (Diags.hasErrorOccurred() || !Gen.getModule())
    return;

  // A function whose address is taken (stored in a table of function
  // pointers, passed as a callback) keeps its type. Read from the AST: in CIR
  // a global initializer holds such an address as a constant, not an op.
  FunctionRefs RefsV;
  // Calls are visited before their callee expressions (pre-order).
  RefsV.TraverseDecl(Ctx.getTranslationUnitDecl());
  llvm::StringSet<> &AddressTaken = RefsV.Taken;
  for (const auto &E : AddressTaken)
    llvm::outs() << "safec-address-taken: " << key(E.getKey()) << "\n";

  Gen.getModule().walk([&](cir::FuncOp F) {
    if (F.isDeclaration())
      return;
    const FunctionDecl *FD = Defs.lookup(F.getSymName());
    if (!FD)
      return;
    std::string Key = key(FD->getName());
    llvm::outs() << "safec-defined: " << Key << "\n";
    arguments(F, Key);
    mlir::Block &Entry = F.getBody().front();
    for (unsigned I = 0; I < Entry.getNumArguments() && I < FD->getNumParams();
         ++I) {
      mlir::BlockArgument A = Entry.getArgument(I);
      QualType T = FD->getParamDecl(I)->getType();
      if (!mlir::isa<cir::PointerType>(A.getType()) || !T->isPointerType() ||
          T->isBoundsAttributedType() || T->getPointeeType()->isVoidType() ||
          T->getPointeeType()->isFunctionType())
        continue;
      // Written as an array ('U32 x[16]'): it has its size already, and
      // __counted_by on it is an error.
      if (llvm::any_of(FD->redecls(), [&](const FunctionDecl *D) {
            return I < D->getNumParams() &&
                   D->getParamDecl(I)->getOriginalType()->isArrayType();
          }))
        continue;
      std::optional<ParamUse> U = useOf(A);
      if (!U)
        continue;
      places(FD, Key, I);
      if (U->Max >= 0)
        llvm::outs() << "safec-need: " << Key << " " << I << " " << U->Max + 1
                     << "\n";
      for (auto [Callee, J] : U->Passes)
        llvm::outs() << "safec-pass: " << Key << " " << I << " " << key(Callee)
                     << " " << J << "\n";
    }
  });
}

class Action : public WrapperFrontendAction {
public:
  explicit Action(std::unique_ptr<FrontendAction> Inner)
      : WrapperFrontendAction(std::move(Inner)) {}

protected:
  std::unique_ptr<ASTConsumer> CreateASTConsumer(CompilerInstance &CI,
                                                 StringRef File) override {
    std::unique_ptr<ASTConsumer> Inner =
        WrapperFrontendAction::CreateASTConsumer(CI, File);
    if (!Inner)
      return nullptr;
    std::vector<std::unique_ptr<ASTConsumer>> Both;
    Both.push_back(std::make_unique<Consumer>(CI));
    Both.push_back(std::move(Inner));
    return std::make_unique<MultiplexConsumer>(std::move(Both));
  }
};

} // namespace

std::unique_ptr<FrontendAction>
cir::wrapWithSafeCInferBounds(std::unique_ptr<FrontendAction> Inner) {
  return std::make_unique<Action>(std::move(Inner));
}
