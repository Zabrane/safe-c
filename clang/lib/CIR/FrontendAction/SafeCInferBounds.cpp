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
// CIR generation), find what each pointer parameter needs, and print one line
// per declaration to edit:
//
//   safec-infer: <file>:<line>:<col> <function> <param> __counted_by(<n>)
//
// The column is where the annotation goes: before the parameter's name.
//
// Rules so far:
//  - Constant indexes: a parameter that is never reassigned and is only
//    indexed by constants 0..k needs __counted_by(k + 1). Every caller is then
//    checked to pass at least k + 1 elements, so a wrong guess is refused or
//    traps; it never makes an access unchecked.
//
//===----------------------------------------------------------------------===//

#include "clang/CIR/FrontendAction/SafeCInferBounds.h"
#include "clang/AST/ASTConsumer.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/Decl.h"
#include "clang/Basic/SourceManager.h"
#include "clang/CIR/CIRGenerator.h"
#include "clang/CIR/Dialect/IR/CIRDialect.h"
#include "clang/CIR/Dialect/Passes.h"
#include "clang/Frontend/CompilerInstance.h"
#include "clang/Frontend/FrontendAction.h"
#include "clang/Frontend/MultiplexConsumer.h"
#include "mlir/Pass/PassManager.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/Support/raw_ostream.h"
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

/// The highest constant index read or written through parameter \p Arg, or
/// nothing if the parameter is reassigned, has its address taken, or is
/// indexed by anything but a non-negative constant.
std::optional<int64_t> highestConstantIndex(mlir::BlockArgument Arg) {
  cir::AllocaOp Slot;
  for (mlir::Operation *U : Arg.getUsers()) {
    auto St = mlir::dyn_cast<cir::StoreOp>(U);
    if (!St || St.getValue() != Arg || Slot)
      return std::nullopt;
    Slot = St.getAddr().getDefiningOp<cir::AllocaOp>();
  }
  if (!Slot)
    return std::nullopt;
  int64_t Max = -1;
  for (mlir::Operation *U : Slot->getUsers()) {
    if (auto St = mlir::dyn_cast<cir::StoreOp>(U)) {
      if (St.getValue() != Arg || St.getAddr() != Slot.getResult())
        return std::nullopt; // reassigned, or the slot's address stored
      continue;
    }
    auto Ld = mlir::dyn_cast<cir::LoadOp>(U);
    if (!Ld)
      return std::nullopt; // address taken
    for (mlir::Operation *LU : Ld.getResult().getUsers()) {
      if (auto PS = mlir::dyn_cast<cir::PtrStrideOp>(LU)) {
        if (PS.getBase() != Ld.getResult())
          return std::nullopt;
        std::optional<int64_t> C = constantIndex(PS.getStride());
        if (!C || *C < 0)
          return std::nullopt;
        Max = std::max(Max, *C);
      } else if (auto L2 = mlir::dyn_cast<cir::LoadOp>(LU)) {
        if (L2.getAddr() == Ld.getResult())
          Max = std::max<int64_t>(Max, 0);
      } else if (auto S2 = mlir::dyn_cast<cir::StoreOp>(LU)) {
        if (S2.getAddr() == Ld.getResult())
          Max = std::max<int64_t>(Max, 0);
      }
      // Other uses (passed on, compared) need no count of their own here.
    }
  }
  if (Max < 0)
    return std::nullopt;
  return Max;
}

class Consumer : public ASTConsumer {
  CompilerInstance &CI;
  SmallVector<DeclGroupRef, 64> Groups;

public:
  explicit Consumer(CompilerInstance &CI) : CI(CI) {}
  bool HandleTopLevelDecl(DeclGroupRef D) override {
    Groups.push_back(D);
    return true;
  }
  void HandleTranslationUnit(ASTContext &Ctx) override;

private:
  void report(const FunctionDecl *FD, unsigned Param, int64_t Count);
};

void Consumer::report(const FunctionDecl *FD, unsigned Param, int64_t Count) {
  SourceManager &SM = CI.getSourceManager();
  // Every declaration of the function gets the same annotation: they must
  // agree under -fsafe-c.
  for (const FunctionDecl *D : FD->redecls()) {
    if (Param >= D->getNumParams())
      continue;
    const ParmVarDecl *P = D->getParamDecl(Param);
    SourceLocation L = P->getLocation();
    if (L.isInvalid() || L.isMacroID() || SM.isInSystemHeader(L) ||
        P->getName().empty())
      continue;
    PresumedLoc PL = SM.getPresumedLoc(L);
    llvm::outs() << "safec-infer: " << PL.getFilename() << ":" << PL.getLine()
                 << ":" << PL.getColumn() << " " << FD->getName() << " "
                 << P->getName() << " __counted_by(" << Count << ")\n";
  }
}

void Consumer::HandleTranslationUnit(ASTContext &Ctx) {
  DiagnosticsEngine &Diags = CI.getDiagnostics();
  if (Diags.hasErrorOccurred())
    return;
  llvm::StringMap<const FunctionDecl *> Defs;
  for (DeclGroupRef G : Groups)
    for (Decl *D : G)
      if (auto *FD = dyn_cast<FunctionDecl>(D))
        if (FD->doesThisDeclarationHaveABody() &&
            !CI.getSourceManager().isInSystemHeader(FD->getLocation()))
          Defs[FD->getName()] = FD;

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

  Gen.getModule().walk([&](cir::FuncOp F) {
    if (F.isDeclaration())
      return;
    const FunctionDecl *FD = Defs.lookup(F.getSymName());
    if (!FD)
      return;
    mlir::Block &Entry = F.getBody().front();
    for (unsigned I = 0; I < Entry.getNumArguments() && I < FD->getNumParams();
         ++I) {
      mlir::BlockArgument A = Entry.getArgument(I);
      QualType T = FD->getParamDecl(I)->getType();
      if (!mlir::isa<cir::PointerType>(A.getType()) || !T->isPointerType() ||
          T->isBoundsAttributedType() || T->getPointeeType()->isVoidType() ||
          T->getPointeeType()->isFunctionType())
        continue;
      // Index 0 alone is what an unannotated pointer already allows.
      if (std::optional<int64_t> Max = highestConstantIndex(A); Max && *Max > 0)
        report(FD, I, *Max + 1);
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
