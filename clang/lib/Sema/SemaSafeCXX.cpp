//===--- SemaSafeCXX.cpp - Safe C++ (-fsafe-cxx) checks ------------------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// Safe C++ splits the work three ways:
//  - temporal safety (dangling borrows, invalidation by a modifying call) is
//    the lifetime analysis (lib/Analysis/LifetimeSafety), run in its sound
//    Safe C++ mode, with every finding an error;
//  - bounds are hardened libc++ with bounded iterators, trapping at run time;
//  - everything neither can see is banned here: raw memory management,
//    casts, pointer arithmetic, unions, borrowing fields, mutable globals,
//    raw pointers into unchecked library code, escaping by-reference lambdas.
// Code in system headers is trusted, like Rust's std. A function or statement
// marked [[clang::suppress("safe-c")]] (or "safe-cxx") is unchecked.
//
//===----------------------------------------------------------------------===//

#include "SemaSafeCXX.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/Attr.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/ExprCXX.h"
#include "clang/AST/RecursiveASTVisitor.h"
#include "clang/AST/StmtCXX.h"
#include "clang/Analysis/Analyses/LifetimeSafety/LifetimeAnnotations.h"
#include "clang/Analysis/Analyses/PostOrderCFGView.h"
#include "clang/Analysis/AnalysisDeclContext.h"
#include "clang/Analysis/CFG.h"
#include "clang/Analysis/FlowSensitive/DataflowWorklist.h"
#include "clang/Basic/DiagnosticSema.h"
#include "clang/Basic/SourceManager.h"
#include "clang/Sema/Sema.h"
#include "llvm/ADT/BitVector.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/ADT/StringSet.h"

using namespace clang;

void clang::SafeCXXInitialize(Sema &S) {
  // Set as user mappings after the command line is processed, so -Wno-...
  // cannot turn a finding back into a warning or off.
  // Left out on purpose: lifetimebound_violation, inapplicable and misplaced
  // lifetimebound only flag annotations that claim more than the body does,
  // which errs on the safe side.
  static const unsigned IDs[] = {
      diag::warn_lifetime_safety_use_after_scope,
      diag::warn_lifetime_safety_use_after_scope_moved,
      diag::warn_lifetime_safety_use_after_free,
      diag::warn_lifetime_safety_return_stack_addr,
      diag::warn_lifetime_safety_return_stack_addr_moved,
      diag::warn_lifetime_safety_invalidation,
      diag::warn_lifetime_safety_invalidated_field,
      diag::warn_lifetime_safety_invalidated_global,
      diag::warn_lifetime_safety_dangling_field,
      diag::warn_lifetime_safety_dangling_field_moved,
      diag::warn_lifetime_safety_dangling_field_lambda_capture,
      diag::warn_lifetime_safety_dangling_global,
      diag::warn_lifetime_safety_dangling_global_moved,
      diag::warn_lifetime_safety_dangling_global_in_main,
      diag::warn_lifetime_safety_capture_by_violation,
      diag::warn_lifetime_safety_noescape_escapes,
      diag::warn_lifetime_safety_field_origin_escape,
      diag::warn_lifetime_safety_destructor_use_after_scope,
      diag::warn_lifetime_safety_destructor_use_after_invalidation,
      // A result that borrows from a parameter the declaration does not name.
      diag::warn_lifetime_safety_intra_tu_param_suggestion,
      diag::warn_lifetime_safety_cross_tu_param_suggestion,
      diag::warn_lifetime_safety_intra_tu_this_suggestion,
      diag::warn_lifetime_safety_cross_tu_this_suggestion,
      // The older statement-level checks catch some cases first.
      diag::warn_ret_stack_addr_ref,
      diag::warn_ret_local_temp_addr_ref,
      diag::warn_dangling_variable,
      diag::warn_dangling_member,
  };
  DiagnosticsEngine &D = S.getDiagnostics();
  // -w drops warnings even when they are mapped to errors.
  D.setIgnoreAllWarnings(false);
  for (unsigned ID : IDs)
    D.setSeverity(ID, diag::Severity::Error, SourceLocation());
  // Undefining or redefining the predefined hardening macros turns bounds
  // checks off.
  D.setSeverityForGroup(diag::Flavor::WarningOrError, "final-macro",
                        diag::Severity::Error);
  // A format string that does not match its arguments reads the wrong memory.
  D.setSeverityForGroup(diag::Flavor::WarningOrError, "format",
                        diag::Severity::Error);
}

static bool isSuppressed(const Attr *A) {
  if (const auto *SA = dyn_cast<SuppressAttr>(A))
    for (StringRef Id : SA->diagnosticIdentifiers())
      if (Id == "safe-c" || Id == "safe-cxx")
        return true;
  return false;
}

static bool isSuppressed(const Decl *D) {
  for (; D; D = dyn_cast_or_null<Decl>(D->getDeclContext())) {
    for (const Attr *A : D->attrs())
      if (isSuppressed(A))
        return true;
    if (const auto *FD = dyn_cast<FunctionDecl>(D))
      if (const FunctionDecl *P = FD->getTemplateInstantiationPattern())
        for (const Attr *A : P->attrs())
          if (isSuppressed(A))
            return true;
  }
  return false;
}

static bool isTrusted(Sema &S, SourceLocation Loc) {
  return Loc.isInvalid() || S.getSourceManager().isInSystemHeader(
                                S.getSourceManager().getExpansionLoc(Loc));
}

static void ban(Sema &S, SourceLocation Loc, StringRef What, StringRef Fix) {
  S.Diag(Loc, diag::err_safe_cxx_banned) << What << Fix;
}

// Library functions that call a by-reference lambda before they return.
static bool callsArgumentSynchronously(const FunctionDecl *FD) {
  if (!FD || !FD->isInStdNamespace() || !FD->getIdentifier())
    return false;
  static const llvm::StringSet<> Names = {
      "sort",           "stable_sort",    "partial_sort",   "nth_element",
      "for_each",       "for_each_n",     "find_if",        "find_if_not",
      "count_if",       "any_of",         "all_of",         "none_of",
      "transform",      "accumulate",     "reduce",         "remove_if",
      "replace_if",     "copy_if",        "partition",      "stable_partition",
      "generate",       "generate_n",     "min_element",    "max_element",
      "minmax_element", "lower_bound",    "upper_bound",    "equal_range",
      "binary_search",  "adjacent_find",  "unique",         "is_sorted",
      "mismatch",       "equal",          "inner_product",  "transform_reduce",
      "erase_if",       "is_partitioned", "partition_point"};
  return Names.contains(FD->getName());
}

static bool isStdMethod(const CXXMethodDecl *MD, StringRef Name) {
  return MD && MD->getIdentifier() && MD->getName() == Name &&
         MD->getParent()->isInStdNamespace();
}

// A pointer the library can rely on: a string literal or a std::string's
// c_str(), both NUL-terminated.
static bool isTerminatedString(const Expr *E) {
  E = E->IgnoreParenImpCasts();
  if (isa<StringLiteral>(E))
    return true;
  if (const auto *MC = dyn_cast<CXXMemberCallExpr>(E))
    return isStdMethod(MC->getMethodDecl(), "c_str");
  return false;
}

namespace {
class BanVisitor : public RecursiveASTVisitor<BanVisitor> {
  Sema &S;
  ASTContext &Ctx;
  llvm::SmallPtrSet<const LambdaExpr *, 4> AllowedLambdas;

public:
  BanVisitor(Sema &S) : S(S), Ctx(S.getASTContext()) {}

  // A lambda body is its own function and is checked as one.
  bool TraverseLambdaExpr(LambdaExpr *LE) {
    WalkUpFromLambdaExpr(LE);
    for (Expr *Init : LE->capture_inits())
      if (Init)
        TraverseStmt(Init);
    return true;
  }

  bool TraverseAttributedStmt(AttributedStmt *AS) {
    for (const Attr *A : AS->getAttrs())
      if (isSuppressed(A))
        return true;
    return RecursiveASTVisitor::TraverseAttributedStmt(AS);
  }

  bool VisitCXXNewExpr(CXXNewExpr *E) {
    ban(S, E->getBeginLoc(), "'new'",
        "use std::make_unique, std::make_shared or a container");
    return true;
  }
  bool VisitCXXDeleteExpr(CXXDeleteExpr *E) {
    ban(S, E->getBeginLoc(), "'delete'",
        "let a std::unique_ptr or a container free the object");
    return true;
  }
  bool VisitCXXReinterpretCastExpr(CXXReinterpretCastExpr *E) {
    ban(S, E->getBeginLoc(), "reinterpret_cast", "use std::bit_cast on values");
    return true;
  }
  bool VisitCXXConstCastExpr(CXXConstCastExpr *E) {
    ban(S, E->getBeginLoc(), "const_cast",
        "take a non-const reference in the first place");
    return true;
  }
  bool VisitCXXStaticCastExpr(CXXStaticCastExpr *E) {
    switch (E->getCastKind()) {
    case CK_BaseToDerived:
    case CK_BaseToDerivedMemberPointer:
      ban(S, E->getBeginLoc(), "a static_cast down a class hierarchy",
          "use dynamic_cast");
      break;
    case CK_BitCast:
      ban(S, E->getBeginLoc(), "a static_cast from 'void *'",
          "keep the pointer's real type");
      break;
    default:
      break;
    }
    return true;
  }
  bool checkCStyleCast(ExplicitCastExpr *E) {
    QualType T = E->getTypeAsWritten();
    if ((T->isPointerType() || T->isReferenceType() ||
         T->isMemberPointerType()) &&
        E->getCastKind() != CK_NullToPointer)
      ban(S, E->getBeginLoc(), "a C-style cast to a pointer or reference type",
          "use a named cast (static_cast, dynamic_cast)");
    return true;
  }
  bool VisitCStyleCastExpr(CStyleCastExpr *E) { return checkCStyleCast(E); }
  bool VisitCXXFunctionalCastExpr(CXXFunctionalCastExpr *E) {
    return checkCStyleCast(E);
  }

  bool VisitBinaryOperator(BinaryOperator *E) {
    switch (E->getOpcode()) {
    case BO_Add:
    case BO_Sub:
    case BO_AddAssign:
    case BO_SubAssign:
      if (E->getLHS()->getType()->isPointerType() ||
          E->getRHS()->getType()->isPointerType())
        ban(S, E->getOperatorLoc(), "pointer arithmetic",
            "use std::span, a container or an index");
      break;
    default:
      break;
    }
    return true;
  }
  bool VisitUnaryOperator(UnaryOperator *E) {
    if (E->isIncrementDecrementOp() &&
        E->getSubExpr()->getType()->isPointerType())
      ban(S, E->getOperatorLoc(), "pointer arithmetic",
          "use std::span, a container or an index");
    // A raw pointer to an object has no length and no lifetime the library
    // can see; Safe C++ code borrows with references instead.
    if (E->getOpcode() == UO_AddrOf && E->getType()->isPointerType())
      ban(S, E->getOperatorLoc(), "taking the address of an object",
          "use a reference");
    return true;
  }
  bool VisitArraySubscriptExpr(ArraySubscriptExpr *E) {
    ban(S, E->getBeginLoc(), "indexing a C array or raw pointer",
        "use std::array, std::vector or std::span, whose operator[] is "
        "checked");
    return true;
  }
  bool VisitVAArgExpr(VAArgExpr *E) {
    ban(S, E->getBeginLoc(), "va_arg", "use a variadic template");
    return true;
  }
  bool VisitAsmStmt(AsmStmt *A) {
    ban(S, A->getBeginLoc(), "inline assembly",
        "move it into an unchecked function");
    return true;
  }
  bool VisitCoroutineBodyStmt(CoroutineBodyStmt *C) {
    ban(S, C->getBeginLoc(), "a coroutine",
        "Safe C++ does not check borrows held across a suspension yet");
    return true;
  }

  bool VisitLambdaExpr(LambdaExpr *LE) {
    if (AllowedLambdas.contains(LE))
      return true;
    for (const LambdaCapture &C : LE->captures())
      if (C.getCaptureKind() == LCK_ByRef || C.getCaptureKind() == LCK_This) {
        ban(S, C.getLocation().isValid() ? C.getLocation() : LE->getBeginLoc(),
            "a lambda that captures by reference and may outlive the call",
            "capture by value, or pass the lambda straight to a standard "
            "algorithm or a [[clang::noescape]] parameter");
        break;
      }
    return true;
  }

  void checkArgs(const FunctionDecl *FD, ArrayRef<const Expr *> Args,
                 unsigned Shift, SourceLocation Loc) {
    for (unsigned I = 0; I < Args.size(); ++I) {
      const Expr *Arg = Args[I];
      const ParmVarDecl *P = I >= Shift && I - Shift < FD->getNumParams()
                                 ? FD->getParamDecl(I - Shift)
                                 : nullptr;
      if (const auto *LE = dyn_cast<LambdaExpr>(Arg->IgnoreImplicit()))
        if (callsArgumentSynchronously(FD) || (P && P->hasAttr<NoEscapeAttr>()))
          AllowedLambdas.insert(LE);
    }
    if (!isTrusted(S, FD->getLocation()))
      return;
    if (FD->isInStdNamespace() && FD->getIdentifier() &&
        FD->getName() == "bit_cast" && FD->getReturnType()->isPointerType())
      ban(S, Loc, "std::bit_cast to a pointer", "keep the pointer's real type");
    // An unchecked library function trusts a raw pointer to be as long as it
    // needs. Only pointers that carry their own end are let through.
    bool HasLength = llvm::any_of(FD->parameters(), [](const ParmVarDecl *P) {
      return P->getType()->isIntegerType();
    });
    for (unsigned I = 0; I < Args.size(); ++I) {
      const Expr *Arg = Args[I];
      QualType T = Arg->getType();
      if (I < Shift || !T->isPointerType() || T->isFunctionPointerType())
        continue;
      if (Arg->isNullPointerConstant(Ctx, Expr::NPC_ValueDependentIsNotNull))
        continue;
      if (!HasLength && isTerminatedString(Arg))
        continue;
      S.Diag(Arg->getBeginLoc(), diag::err_safe_cxx_unchecked_pointer_arg)
          << FD << HasLength;
    }
  }

  bool VisitCallExpr(CallExpr *CE) {
    // An immediately called lambda cannot outlive its captures.
    if (const auto *OC = dyn_cast<CXXOperatorCallExpr>(CE);
        OC && OC->getOperator() == OO_Call && OC->getNumArgs() > 0)
      if (const auto *LE =
              dyn_cast<LambdaExpr>(OC->getArg(0)->IgnoreImplicit()))
        AllowedLambdas.insert(LE);
    const FunctionDecl *FD = CE->getDirectCallee();
    if (!FD)
      return true;
    unsigned Shift = 0;
    if (isa<CXXOperatorCallExpr>(CE))
      if (const auto *MD = dyn_cast<CXXMethodDecl>(FD);
          MD && MD->isImplicitObjectMemberFunction())
        Shift = 1;
    SmallVector<const Expr *, 4> Args(CE->arguments());
    checkArgs(FD, Args, Shift, CE->getBeginLoc());
    return true;
  }
  bool VisitCXXConstructExpr(CXXConstructExpr *CE) {
    SmallVector<const Expr *, 4> Args(CE->arguments());
    checkArgs(CE->getConstructor(), Args, 0, CE->getBeginLoc());
    return true;
  }
};

// Rust's rule for moves, on local variables: after std::move(x), x may not
// be used until it is assigned again.
class MoveChecker {
  Sema &S;
  AnalysisDeclContext &AC;
  llvm::DenseMap<const VarDecl *, unsigned> Index;
  SmallVector<const VarDecl *, 8> Vars;
  llvm::DenseMap<const Stmt *, unsigned> Moves, Revives;
  llvm::SmallPtrSet<const Expr *, 8> AssignedRefs;
  llvm::DenseMap<unsigned, const Stmt *> MoveSite;
  llvm::SmallPtrSet<const VarDecl *, 4> Reported;

  std::optional<unsigned> tracked(const Expr *E) {
    const auto *DRE = dyn_cast<DeclRefExpr>(E->IgnoreParenImpCasts());
    if (!DRE)
      return std::nullopt;
    const auto *VD = dyn_cast<VarDecl>(DRE->getDecl());
    if (!VD || !VD->isLocalVarDeclOrParm() || VD->getType()->isReferenceType())
      return std::nullopt;
    auto [It, New] = Index.try_emplace(VD, Vars.size());
    if (New)
      Vars.push_back(VD);
    return It->second;
  }

  void collect(const Stmt *St) {
    if (const auto *CE = dyn_cast<CallExpr>(St)) {
      const FunctionDecl *FD = CE->getDirectCallee();
      if (FD && FD->isInStdNamespace() && FD->getIdentifier() &&
          FD->getName() == "move" && CE->getNumArgs() == 1)
        if (auto I = tracked(CE->getArg(0)))
          Moves[St] = *I;
      if (const auto *OC = dyn_cast<CXXOperatorCallExpr>(St);
          OC && OC->getOperator() == OO_Equal)
        if (auto I = tracked(OC->getArg(0))) {
          Revives[St] = *I;
          AssignedRefs.insert(OC->getArg(0)->IgnoreParenImpCasts());
        }
    } else if (const auto *BO = dyn_cast<BinaryOperator>(St);
               BO && BO->getOpcode() == BO_Assign) {
      if (auto I = tracked(BO->getLHS())) {
        Revives[St] = *I;
        AssignedRefs.insert(BO->getLHS()->IgnoreParenImpCasts());
      }
    }
  }

  void transfer(const CFGBlock &B, llvm::BitVector &State, bool Report) {
    for (const CFGElement &E : B) {
      auto CS = E.getAs<CFGStmt>();
      if (!CS)
        continue;
      const Stmt *St = CS->getStmt();
      if (Report)
        if (const auto *DRE = dyn_cast<DeclRefExpr>(St);
            DRE && !AssignedRefs.contains(DRE))
          if (auto It = Index.find(dyn_cast<VarDecl>(DRE->getDecl()));
              It != Index.end() && State.test(It->second) &&
              Reported.insert(It->first).second) {
            S.Diag(DRE->getLocation(), diag::err_safe_cxx_use_after_move)
                << It->first->getName();
            if (const Stmt *M = MoveSite.lookup(It->second))
              S.Diag(M->getBeginLoc(), diag::note_safe_cxx_moved_here);
          }
      if (auto It = Moves.find(St); It != Moves.end()) {
        State.set(It->second);
        MoveSite[It->second] = St;
      }
      if (auto It = Revives.find(St); It != Revives.end())
        State.reset(It->second);
    }
  }

public:
  MoveChecker(Sema &S, AnalysisDeclContext &AC) : S(S), AC(AC) {}

  void run() {
    CFG *Cfg = AC.getCFG();
    if (!Cfg)
      return;
    for (const CFGBlock *B : *Cfg)
      for (const CFGElement &E : *B)
        if (auto CS = E.getAs<CFGStmt>())
          collect(CS->getStmt());
    if (Moves.empty())
      return;
    unsigned N = Vars.size();
    std::vector<llvm::BitVector> Out(Cfg->getNumBlockIDs(), llvm::BitVector(N));
    auto In = [&](const CFGBlock &B) {
      llvm::BitVector State(N);
      for (const CFGBlock *P : B.preds())
        if (P)
          State |= Out[P->getBlockID()];
      return State;
    };
    ForwardDataflowWorklist WL(*Cfg, AC);
    for (const CFGBlock *B : *Cfg)
      WL.enqueueBlock(B);
    while (const CFGBlock *B = WL.dequeue()) {
      llvm::BitVector State = In(*B);
      transfer(*B, State, /*Report=*/false);
      if (State != Out[B->getBlockID()]) {
        Out[B->getBlockID()] = State;
        WL.enqueueSuccessors(B);
      }
    }
    for (const CFGBlock *B : *Cfg) {
      llvm::BitVector State = In(*B);
      transfer(*B, State, /*Report=*/true);
    }
  }
};
} // namespace

void clang::SafeCXXCheckFunction(Sema &S, const Decl *D,
                                 AnalysisDeclContext &AC) {
  if (isTrusted(S, D->getLocation()) || isSuppressed(D))
    return;
  if (const auto *FD = dyn_cast<FunctionDecl>(D)) {
    if (FD->isVariadic())
      ban(S, FD->getLocation(), "a C variadic function",
          "use a variadic template");
    // The body of a defaulted or deleted function is compiler-generated.
    if (FD->isDefaulted())
      return;
  }
  BanVisitor V(S);
  V.TraverseStmt(const_cast<Stmt *>(D->getBody()));
  if (const auto *Ctor = dyn_cast<CXXConstructorDecl>(D))
    for (const CXXCtorInitializer *I : Ctor->inits())
      if (I->isWritten())
        V.TraverseStmt(I->getInit());
  MoveChecker(S, AC).run();
}

void clang::SafeCXXCheckRecord(Sema &S, const CXXRecordDecl *RD) {
  if (RD->isLambda() || RD->isImplicit() || isTrusted(S, RD->getLocation()) ||
      isSuppressed(RD))
    return;
  if (RD->isUnion()) {
    ban(S, RD->getLocation(), "a union", "use std::variant");
    return;
  }
  for (const FieldDecl *F : RD->fields()) {
    QualType T = F->getType();
    if (F->isMutable())
      ban(S, F->getLocation(), "a 'mutable' field",
          "const methods must not change the object");
    if ((T->isPointerType() && !T->isFunctionPointerType()) ||
        T->isReferenceType() || lifetimes::isGslPointerType(T))
      // A borrow stored in an object outlives anything the analysis can
      // follow. Owning types and indices can be stored.
      ban(S, F->getLocation(),
          "a field holding a raw pointer, reference or view",
          "store an owning type (std::string, std::vector, std::unique_ptr, "
          "std::shared_ptr) or an index");
  }
}

void clang::SafeCXXCheckVar(Sema &S, const VarDecl *VD) {
  if (!VD->hasGlobalStorage() || VD->isConstexpr() ||
      VD->getType().isConstQualified() || isTrusted(S, VD->getLocation()) ||
      isSuppressed(VD) || isa<ParmVarDecl>(VD))
    return;
  // Any function could modify it while a caller holds a borrow into it.
  ban(S, VD->getLocation(), "a mutable global or static variable",
      "pass it as a parameter, or make it const");
}
