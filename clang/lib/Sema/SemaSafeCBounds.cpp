//===--- SemaSafeCBounds.cpp - Safe C static bounds -----------------------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// Safe C static bounds (safe-c-notes/static-bounds.md). Every expression at
// which CodeGen would emit a bounds check is an obligation. A flow-sensitive
// analysis over the CFG proves it from facts of the form 'x - y <= c' between
// integer variables (and ghost variables for the offset and count of local
// pointers), or reports it with the check to write. CodeGen emits no check for
// a proven obligation, keeps it for one in __unsafe code or a system header,
// and treats any other as a compiler bug.
//
// Values are mathematical integers. Signed arithmetic of int rank or more is
// exact because Safe C traps signed overflow; unsigned arithmetic is exact
// only where the facts show it does not wrap. Pointer offsets and counts are
// in bytes from the pointer's lower bound.
//
//===----------------------------------------------------------------------===//

#include "SemaSafeCBounds.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/Attr.h"
#include "clang/AST/Decl.h"
#include "clang/AST/Expr.h"
#include "clang/AST/ParentMap.h"
#include "clang/AST/StmtVisitor.h"
#include "clang/Analysis/AnalysisDeclContext.h"
#include "clang/Analysis/CFG.h"
#include "clang/Basic/SourceManager.h"
#include "clang/Lex/Lexer.h"
#include "clang/Sema/Sema.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/DenseSet.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringExtras.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/Support/CommandLine.h"
#include "llvm/Support/Path.h"
#include "llvm/Support/SaveAndRestore.h"
#include "llvm/Support/raw_ostream.h"
#include <optional>
#include <set>

using namespace clang;

// Forces the CodeGen backstop in tests: proofs are made but not recorded.
static llvm::cl::opt<bool> SafeCBoundsDropProofs(
    "safe-c-bounds-drop-proofs", llvm::cl::Hidden, llvm::cl::init(false),
    llvm::cl::desc("Safe C: do not record proven bounds obligations (tests "
                   "the CodeGen backstop)"));

namespace {

using VarId = unsigned;
constexpr VarId Zero = 0;
// Facts beyond this magnitude are dropped, so sums of two never overflow.
constexpr int64_t Big = int64_t(1) << 61;

/// S * V + C, or C alone when V is Zero. S > 0.
struct Term {
  bool Known = false;
  VarId V = Zero;
  int64_t S = 1;
  int64_t C = 0;
  static Term cst(int64_t C) { return {true, Zero, 1, C}; }
  static Term var(VarId V, int64_t C = 0) { return {true, V, 1, C}; }
  bool isConst() const { return Known && V == Zero; }
};

static bool addOv(int64_t A, int64_t B, int64_t &R) {
  return __builtin_add_overflow(A, B, &R) || R > Big || R < -Big;
}
static bool mulOv(int64_t A, int64_t B, int64_t &R) {
  return __builtin_mul_overflow(A, B, &R) || R > Big || R < -Big;
}

static int64_t floorDiv(int64_t A, int64_t B) {
  int64_t Q = A / B;
  if ((A % B != 0) && ((A < 0) != (B < 0)))
    --Q;
  return Q;
}

static Term addTerms(Term A, Term B) {
  if (!A.Known || !B.Known)
    return {};
  int64_t C;
  if (addOv(A.C, B.C, C))
    return {};
  if (A.V == Zero)
    return {true, B.V, B.S, C};
  if (B.V == Zero)
    return {true, A.V, A.S, C};
  return {};
}
static Term scaleTerm(Term A, int64_t K) {
  if (!A.Known || K <= 0)
    return {};
  Term R = A;
  if (mulOv(A.S, K, R.S) || mulOv(A.C, K, R.C))
    return {};
  return R;
}
static Term negConst(Term A) {
  if (!A.isConst())
    return {};
  return Term::cst(-A.C);
}

/// A closed set of difference constraints: D[(x, y)] = c means x - y <= c.
struct State {
  bool Live = false;
  llvm::DenseMap<uint64_t, int64_t> D;
  /// Local pointers whose ghost offset and count are known, with the bytes one
  /// ghost step stands for.
  llvm::DenseMap<const VarDecl *, int64_t> Unit;

  static uint64_t key(VarId X, VarId Y) { return (uint64_t(X) << 32) | Y; }
  static VarId fst(uint64_t K) { return VarId(K >> 32); }
  static VarId snd(uint64_t K) { return VarId(K & 0xffffffff); }

  std::optional<int64_t> get(VarId X, VarId Y) const {
    if (X == Y)
      return 0;
    auto It = D.find(key(X, Y));
    if (It == D.end())
      return std::nullopt;
    return It->second;
  }

  /// Adds x - y <= c and closes the set again.
  void addLE(VarId X, VarId Y, int64_t C) {
    if (!Live || C > Big || C < -Big)
      return;
    if (X == Y) {
      if (C < 0)
        Live = false;
      return;
    }
    if (auto Old = get(X, Y); Old && *Old <= C)
      return;
    llvm::SmallVector<std::pair<VarId, int64_t>, 8> In{{X, 0}}, Out{{Y, 0}};
    for (auto &[K, V] : D) {
      if (snd(K) == X)
        In.push_back({fst(K), V});
      if (fst(K) == Y)
        Out.push_back({snd(K), V});
    }
    for (auto [U, A] : In)
      for (auto [W, B] : Out) {
        int64_t T, R;
        if (addOv(A, C, T) || addOv(T, B, R))
          continue;
        if (U == W) {
          if (R < 0) {
            Live = false;
            return;
          }
          continue;
        }
        auto [It, New] = D.try_emplace(key(U, W), R);
        if (!New)
          It->second = std::min(It->second, R);
      }
  }
  void kill(VarId X) {
    llvm::SmallVector<uint64_t, 8> Del;
    for (auto &[K, V] : D)
      if (fst(K) == X || snd(K) == X)
        Del.push_back(K);
    for (uint64_t K : Del)
      D.erase(K);
  }
  /// x becomes x + k.
  void shift(VarId X, int64_t K) {
    llvm::SmallVector<std::pair<uint64_t, int64_t>, 8> New;
    llvm::SmallVector<uint64_t, 8> Del;
    for (auto &[Key, V] : D) {
      int64_t R = V;
      if (fst(Key) == X && addOv(V, K, R)) {
        Del.push_back(Key);
        continue;
      }
      if (snd(Key) == X && addOv(V, -K, R)) {
        Del.push_back(Key);
        continue;
      }
      if (fst(Key) == X || snd(Key) == X)
        New.push_back({Key, R});
    }
    for (uint64_t Key : Del)
      D.erase(Key);
    for (auto [Key, R] : New)
      D[Key] = R;
  }
  std::optional<int64_t> ub(VarId X) const { return get(X, Zero); }
  std::optional<int64_t> lb(VarId X) const {
    if (auto V = get(Zero, X))
      return -*V;
    return std::nullopt;
  }
  bool operator==(const State &O) const {
    if (Live != O.Live)
      return false;
    if (!Live)
      return true;
    return D == O.D && Unit == O.Unit;
  }
};

/// Joins B into A (A becomes the weaker of the two).
static void joinInto(State &A, const State &B) {
  if (!B.Live)
    return;
  if (!A.Live) {
    A = B;
    return;
  }
  llvm::SmallVector<uint64_t, 8> Del;
  for (auto &[K, V] : A.D) {
    auto It = B.D.find(K);
    if (It == B.D.end())
      Del.push_back(K);
    else
      V = std::max(V, It->second);
  }
  for (uint64_t K : Del)
    A.D.erase(K);
  llvm::SmallVector<const VarDecl *, 4> DelU;
  for (auto &[VD, U] : A.Unit) {
    auto It = B.Unit.find(VD);
    if (It == B.Unit.end() || It->second != U)
      DelU.push_back(VD);
  }
  for (const VarDecl *VD : DelU)
    A.Unit.erase(VD);
}

/// Keeps only what Old already said and New still says, unweakened: the facts
/// at a loop head are the ones the back edge preserves.
static void widen(State &New, const State &Old) {
  if (!Old.Live || !New.Live)
    return;
  llvm::SmallVector<uint64_t, 8> Del;
  for (auto &[K, V] : New.D) {
    auto It = Old.D.find(K);
    if (It == Old.D.end() || V > It->second)
      Del.push_back(K);
  }
  for (uint64_t K : Del)
    New.D.erase(K);
}

enum class OblKind {
  Subscript,
  Deref,
  Member,
  ToSingle,
  ToIndexable,
  IndexableArith,
  BoundsCheck,
  FlexCount,
  Ctype,
  TermStep,
  TermAssign,
  TermFromIndexable,
};

struct Obligation {
  const Expr *E;
  OblKind Kind;
};

/// What is known about a pointer value: its offset from its lower bound and
/// the size of its bounds, both in bytes.
struct PtrVal {
  bool Known = false;
  bool Null = false;
  Term Off, Cnt;
  /// How the count reads in the source, in elements of CountElem bytes.
  std::string CountText;
  int64_t CountElem = 0;
  /// Bytes from the pointer to where CountText starts counting.
  int64_t CountOff = 0;
  /// The expression the bounds come from; two pointers compare only if both
  /// come from the same one.
  const Expr *Root = nullptr;
};

static bool isCtypeCall(const CallExpr *CE) {
  const FunctionDecl *FD = CE->getDirectCallee();
  if (!FD || !FD->getIdentifier() || !FD->isExternC() ||
      CE->getNumArgs() != 1 || FD->getNumParams() != 1 ||
      !FD->getParamDecl(0)->getType()->isSpecificBuiltinType(
          BuiltinType::Int) ||
      !FD->getReturnType()->isSpecificBuiltinType(BuiltinType::Int))
    return false;
  return llvm::is_contained({"isalnum", "isalpha", "isblank", "iscntrl",
                             "isdigit", "isgraph", "islower", "isprint",
                             "ispunct", "isspace", "isupper", "isxdigit",
                             "tolower", "toupper"},
                            FD->getName());
}

static bool isWidePtr(QualType T) {
  const auto *PT = T->getAs<PointerType>();
  return PT && !PT->hasRawPointerLayout();
}

/// The node the CFG lists for a wrapper CodeGen checks before evaluating.
static const Stmt *triggerOf(const Expr *E) {
  while (true) {
    E = E->IgnoreParens();
    if (const auto *MSE = dyn_cast<MaterializeSequenceExpr>(E))
      E = MSE->getWrappedExpr();
    else if (const auto *BCE = dyn_cast<BoundsCheckExpr>(E))
      E = BCE->getGuardedExpr();
    else if (const auto *PBCE = dyn_cast<PredefinedBoundsCheckExpr>(E))
      E = PBCE->getGuardedExpr();
    else if (const auto *FE = dyn_cast<FullExpr>(E))
      E = FE->getSubExpr();
    else
      return E;
  }
}

/// Finds every obligation in a body, as CodeGen decides where to check.
class Collector {
public:
  llvm::SmallVector<Obligation, 32> Obls;
  llvm::DenseSet<const VarDecl *> AddressTaken;
  llvm::DenseSet<const Stmt *> Seen;

  void walk(const Stmt *S, const Stmt *Parent) {
    if (!S || !Seen.insert(S).second)
      return;
    if (isa<UnaryExprOrTypeTraitExpr, OffsetOfExpr, BlockExpr>(S))
      return;
    if (const auto *GSE = dyn_cast<GenericSelectionExpr>(S)) {
      if (!GSE->isResultDependent())
        walk(GSE->getResultExpr(), S);
      return;
    }
    if (const auto *CE = dyn_cast<ChooseExpr>(S)) {
      walk(CE->getChosenSubExpr(), S);
      return;
    }
    if (const auto *E = dyn_cast<Expr>(S))
      classify(E, Parent);
    if (const auto *OVE = dyn_cast<OpaqueValueExpr>(S))
      walk(OVE->getSourceExpr(), S);
    if (const auto *GA = dyn_cast<GCCAsmStmt>(S))
      for (const Expr *O : GA->outputs())
        markAddressTaken(O);
    // A parenthesized operand counts as the operand of what is outside.
    const Stmt *Self = isa<ParenExpr>(S) ? Parent : S;
    for (const Stmt *C : S->children())
      walk(C, Self);
  }

private:
  void markAddressTaken(const Expr *E) {
    while (true) {
      E = E->IgnoreParenImpCasts();
      if (const auto *ME = dyn_cast<MemberExpr>(E); ME && !ME->isArrow())
        E = ME->getBase();
      else if (const auto *ASE = dyn_cast<ArraySubscriptExpr>(E))
        E = ASE->getBase();
      else
        break;
    }
    if (const auto *DRE = dyn_cast<DeclRefExpr>(E))
      if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl()))
        AddressTaken.insert(VD);
  }

  void classify(const Expr *E, const Stmt *Parent) {
    if (const auto *UO = dyn_cast<UnaryOperator>(E)) {
      if (UO->getOpcode() == UO_AddrOf)
        markAddressTaken(UO->getSubExpr());
      if (UO->getOpcode() == UO_Deref && isWidePtr(UO->getSubExpr()->getType()))
        Obls.push_back({E, OblKind::Deref});
      if (UO->isIncrementDecrementOp()) {
        QualType T = UO->getSubExpr()->getType();
        if (T->isValueTerminatedType() && UO->isIncrementOp())
          Obls.push_back({E, OblKind::TermStep});
        else if (T->isIndexablePointerType())
          Obls.push_back({E, OblKind::IndexableArith});
      }
      return;
    }
    if (const auto *ASE = dyn_cast<ArraySubscriptExpr>(E)) {
      if (!ASE->getBase()->getType()->isPointerTypeWithBounds())
        return;
      // '&a[i]' reads nothing and is not checked; a row of a 2-D array is.
      if (const auto *P = dyn_cast_or_null<UnaryOperator>(Parent);
          P && P->getOpcode() == UO_AddrOf && !E->getType()->isArrayType())
        return;
      Obls.push_back({E, OblKind::Subscript});
      return;
    }
    if (const auto *ME = dyn_cast<MemberExpr>(E)) {
      if (ME->isArrow() && isWidePtr(ME->getBase()->getType()))
        Obls.push_back({E, OblKind::Member});
      return;
    }
    if (const auto *CE = dyn_cast<CastExpr>(E)) {
      if (CE->getCastKind() != CK_BoundsSafetyPointerCast)
        return;
      QualType Src = CE->getSubExpr()->getType(), Dst = CE->getType();
      if (!Src->isPointerTypeWithBounds())
        return;
      if (Dst->isSinglePointerType() && !Dst->isBoundsAttributedType())
        Obls.push_back({E, OblKind::ToSingle});
      else if (Dst->isIndexablePointerType() &&
               Src->isBidiIndexablePointerType())
        Obls.push_back({E, OblKind::ToIndexable});
      return;
    }
    if (isa<BoundsCheckExpr>(E)) {
      Obls.push_back({E, OblKind::BoundsCheck});
      return;
    }
    if (isa<PredefinedBoundsCheckExpr>(E)) {
      Obls.push_back({E, OblKind::FlexCount});
      return;
    }
    if (isa<TerminatedByFromIndexableExpr>(E)) {
      Obls.push_back({E, OblKind::TermFromIndexable});
      return;
    }
    if (const auto *CE = dyn_cast<CallExpr>(E)) {
      if (isCtypeCall(CE))
        Obls.push_back({E, OblKind::Ctype});
      return;
    }
    if (const auto *BO = dyn_cast<BinaryOperator>(E)) {
      if (BO->isAssignmentOp()) {
        const Expr *L = BO->getLHS()->IgnoreParenCasts();
        const Expr *PtrE = nullptr;
        if (const auto *U = dyn_cast<UnaryOperator>(L);
            U && U->getOpcode() == UO_Deref)
          PtrE = U->getSubExpr();
        else if (const auto *A = dyn_cast<ArraySubscriptExpr>(L))
          PtrE = A->getBase();
        if (PtrE && PtrE->getType()->getAs<ValueTerminatedType>() &&
            (BO->getOpcode() == BO_Assign || isa<CompoundAssignOperator>(BO)))
          Obls.push_back({E, OblKind::TermAssign});
      }
      if (BO->getOpcode() == BO_Add || BO->getOpcode() == BO_Sub ||
          BO->getOpcode() == BO_AddAssign || BO->getOpcode() == BO_SubAssign) {
        const Expr *P = BO->getLHS()->getType()->isPointerType() ? BO->getLHS()
                        : BO->getRHS()->getType()->isPointerType()
                            ? BO->getRHS()
                            : nullptr;
        if (P && !BO->getType()->isIntegerType()) {
          if (P->getType()->isValueTerminatedType())
            Obls.push_back({E, OblKind::TermStep});
          else if (P->getType()->isIndexablePointerType())
            Obls.push_back({E, OblKind::IndexableArith});
        }
      }
    }
  }
};

/// Why an obligation was not proven, for the error.
struct Failure {
  bool BoundsKnown = false;
  bool LowerFails = false, UpperFails = false;
  PtrVal P;
  const Expr *Index = nullptr;
};

class Analyzer {
  Sema &S;
  ASTContext &Ctx;
  const Decl *D;
  CFG *G;
  Collector Col;

  struct VarInfo {
    QualType Ty;
    const VarDecl *Root = nullptr;
    bool Path = false;
  };
  std::vector<VarInfo> Vars{VarInfo()};
  llvm::DenseMap<const VarDecl *, VarId> IntVars, GhostOff, GhostCnt;
  llvm::StringMap<VarId> Paths;
  llvm::DenseMap<const Expr *, VarId> Temps;
  llvm::SmallVector<VarId, 8> UsedTemps;
  llvm::DenseMap<const Stmt *, llvm::SmallVector<unsigned, 1>> Triggers;
  llvm::DenseSet<const Expr *> ExactIncs;
  bool Strict = false;
  bool InUnsafeCode = false;
  State *St = nullptr;

  /// Per obligation: visited in the final pass, and proven at every visit.
  llvm::DenseMap<const Expr *, bool> Verdict;
  llvm::DenseMap<const Expr *, Failure> Failures;

public:
  Analyzer(Sema &S, const Decl *D, CFG *G)
      : S(S), Ctx(S.getASTContext()), D(D), G(G) {}

  void run();

private:
  //===--- Variables
  //-------------------------------------------------------===//

  VarId newVar(QualType Ty, const VarDecl *Root = nullptr, bool Path = false) {
    Vars.push_back({Ty, Root, Path});
    return Vars.size() - 1;
  }

  bool isLocal(const VarDecl *VD) const {
    return VD && VD->hasLocalStorage() &&
           !VD->getType().isVolatileQualified() && !VD->hasAttr<BlocksAttr>() &&
           !Col.AddressTaken.count(VD) &&
           VD->getDeclContext() == dyn_cast<DeclContext>(D);
  }
  std::optional<VarId> intVar(const VarDecl *VD) {
    if (!isLocal(VD) || !VD->getType()->isIntegralOrEnumerationType() ||
        VD->getType()->isAtomicType())
      return std::nullopt;
    auto [It, New] = IntVars.try_emplace(VD, 0);
    if (New)
      It->second = newVar(VD->getType(), VD);
    return It->second;
  }
  bool isPtrVar(const VarDecl *VD) const {
    return isLocal(VD) && VD->getType()->isBidiIndexablePointerType();
  }
  VarId ghost(llvm::DenseMap<const VarDecl *, VarId> &M, const VarDecl *VD) {
    auto [It, New] = M.try_emplace(VD, 0);
    if (New)
      It->second = newVar(Ctx.getPointerDiffType(), VD);
    return It->second;
  }
  VarId tempFor(const Expr *E, QualType Ty) {
    auto [It, New] = Temps.try_emplace(E, 0);
    if (New)
      It->second = newVar(Ty);
    St->kill(It->second);
    UsedTemps.push_back(It->second);
    return It->second;
  }
  void dropTemps() {
    for (VarId T : UsedTemps)
      St->kill(T);
    UsedTemps.clear();
  }

  //===--- Integer types
  //---------------------------------------------------===//

  /// The range of T, each end absent when it is beyond what facts hold.
  std::pair<std::optional<int64_t>, std::optional<int64_t>>
  typeRange(QualType T) const {
    T = T.getCanonicalType();
    if (const auto *ET = T->getAs<EnumType>())
      T = ET->getDecl()->getIntegerType();
    if (T.isNull() || !T->isIntegerType())
      return {std::nullopt, std::nullopt};
    if (T->isBooleanType())
      return {0, 1};
    unsigned W = Ctx.getIntWidth(T);
    bool Signed = T->isSignedIntegerType();
    auto Clip = [](llvm::APInt V, bool Sgn) -> std::optional<int64_t> {
      if (Sgn ? V.getSignificantBits() > 62 : V.getActiveBits() > 61)
        return std::nullopt;
      return Sgn ? V.getSExtValue() : int64_t(V.getZExtValue());
    };
    if (Signed)
      return {Clip(llvm::APInt::getSignedMinValue(W), true),
              Clip(llvm::APInt::getSignedMaxValue(W), true)};
    return {0, Clip(llvm::APInt::getMaxValue(W), false)};
  }
  /// The largest value of T, saturated: types of more than 62 bits all read
  /// as "large".
  int64_t typeMax(QualType T) const {
    auto [Lo, Hi] = typeRange(T);
    return Hi ? *Hi : Big + 1;
  }
  void addRange(VarId V, QualType T) {
    auto [Lo, Hi] = typeRange(T);
    if (Lo)
      St->addLE(Zero, V, -*Lo);
    if (Hi)
      St->addLE(V, Zero, *Hi);
  }
  Term rangeTemp(const Expr *Key, QualType T) {
    VarId V = tempFor(Key, T);
    addRange(V, T);
    return Term::var(V);
  }

  /// T provably lies within Ty's range.
  bool fits(Term T, QualType Ty) {
    if (!T.Known)
      return false;
    auto [Lo, Hi] = typeRange(Ty);
    if (!Lo && !Ty->isSignedIntegerOrEnumerationType())
      Lo = 0;
    if (Lo && !proveLE(Term::cst(*Lo), T, 0))
      return false;
    if (Hi)
      return proveLE(T, Term::cst(*Hi), 0);
    // A type too wide for facts: T fits if it is at most a variable whose own
    // type is no wider.
    if (T.V == Zero || T.S != 1)
      return T.V == Zero || St->ub(T.V).has_value();
    if (T.C <= 0 && typeMax(Vars[T.V].Ty) <= typeMax(Ty) &&
        isUnsignedOrSame(Vars[T.V].Ty, Ty))
      return true;
    if (St->ub(T.V))
      return true;
    for (auto &[K, C] : St->D) {
      if (State::fst(K) != T.V || State::snd(K) == Zero)
        continue;
      VarId Y = State::snd(K);
      int64_t R;
      if (!addOv(C, T.C, R) && R <= 0 && !Vars[Y].Ty.isNull() &&
          Ctx.getIntWidth(Vars[Y].Ty) <= Ctx.getIntWidth(Ty))
        return true;
    }
    return false;
  }
  bool isUnsignedOrSame(QualType A, QualType B) const {
    return Ctx.getIntWidth(A) <= Ctx.getIntWidth(B);
  }
  bool exactArith(QualType Ty) const {
    // Signed overflow traps in Safe C; narrower types are computed in int and
    // converted back, which wraps without a trap.
    return !Strict && Ty->isSignedIntegerOrEnumerationType() &&
           Ctx.getIntWidth(Ty) >= Ctx.getIntWidth(Ctx.IntTy);
  }
  Term checked(Term T, QualType Ty, const Expr *Key) {
    if (T.Known && (exactArith(Ty) || fits(T, Ty)))
      return T;
    return rangeTemp(Key, Ty);
  }

  //===--- Facts
  //-----------------------------------------------------------===//

  /// Records A <= B + K.
  void assertLE(Term A, Term B, int64_t K) {
    if (!A.Known || !B.Known || !St->Live)
      return;
    int64_t R;
    if (addOv(B.C, K, R) || addOv(R, -A.C, R))
      return;
    // A.S*x <= B.S*y + R
    if (A.V == Zero && B.V == Zero) {
      if (R < 0)
        St->Live = false;
      return;
    }
    if (B.V == Zero) {
      St->addLE(A.V, Zero, floorDiv(R, A.S));
      return;
    }
    if (A.V == Zero) {
      // B.S*y >= -R
      St->addLE(Zero, B.V, floorDiv(R, B.S));
      return;
    }
    if (A.S == B.S)
      St->addLE(A.V, B.V, floorDiv(R, A.S));
  }
  /// A <= B + K follows from the facts.
  bool proveLE(Term A, Term B, int64_t K) {
    if (!A.Known || !B.Known)
      return false;
    if (!St->Live)
      return true;
    int64_t R;
    if (addOv(B.C, K, R) || addOv(R, -A.C, R))
      return false;
    if (A.V == Zero && B.V == Zero)
      return R >= 0;
    if (A.V != Zero && B.V != Zero && A.S == B.S)
      if (auto C = St->get(A.V, B.V); C && *C <= floorDiv(R, A.S))
        return true;
    // Through constant bounds: max(A.S*x) <= min(B.S*y) + R.
    int64_t MaxA = 0, MinB = 0;
    if (A.V != Zero) {
      auto U = St->ub(A.V);
      if (!U || mulOv(*U, A.S, MaxA))
        return false;
    }
    if (B.V != Zero) {
      auto L = St->lb(B.V);
      if (!L || mulOv(*L, B.S, MinB))
        return false;
    }
    int64_t T;
    return !addOv(MinB, R, T) && MaxA <= T;
  }
  void assertEq(VarId X, Term T) {
    assertLE(Term::var(X), T, 0);
    assertLE(T, Term::var(X), 0);
  }

  //===--- Integer expressions
  //---------------------------------------------===//

  std::optional<int64_t> constant(const Expr *E) {
    if (E->isValueDependent() || E->HasSideEffects(Ctx))
      return std::nullopt;
    Expr::EvalResult R;
    if (!E->EvaluateAsInt(R, Ctx))
      return std::nullopt;
    llvm::APSInt V = R.Val.getInt();
    if (V.isSigned() ? V.getSignificantBits() > 62 : V.getActiveBits() > 61)
      return std::nullopt;
    return V.getExtValue();
  }
  static bool isLeaf(const Expr *E) {
    return isa<IntegerLiteral, CharacterLiteral, UnaryExprOrTypeTraitExpr,
               ConstantExpr>(E) ||
           (isa<DeclRefExpr>(E) &&
            isa<EnumConstantDecl>(cast<DeclRefExpr>(E)->getDecl()));
  }

  /// A path of '.' fields from a local, or one '->' from a local pointer and
  /// then '.' fields: memory only stores of a compatible type can change.
  std::optional<std::string> pathKey(const Expr *L, const VarDecl *&Root) {
    std::string Key;
    L = L->IgnoreParens();
    while (const auto *ME = dyn_cast<MemberExpr>(L)) {
      const auto *FD = dyn_cast<FieldDecl>(ME->getMemberDecl());
      if (!FD || FD->getParent()->isUnion() ||
          FD->getType().isVolatileQualified() || FD->getType()->isAtomicType())
        return std::nullopt;
      Key = "." + llvm::utohexstr(uintptr_t(FD)) + Key;
      if (ME->isArrow()) {
        const Expr *B = ME->getBase()->IgnoreParenImpCasts();
        if (const auto *OVE = dyn_cast<OpaqueValueExpr>(B))
          B = OVE->getSourceExpr()->IgnoreParenImpCasts();
        const auto *DRE = dyn_cast<DeclRefExpr>(B);
        const auto *VD = DRE ? dyn_cast<VarDecl>(DRE->getDecl()) : nullptr;
        if (!isLocal(VD))
          return std::nullopt;
        Root = VD;
        return llvm::utohexstr(uintptr_t(VD)) + "->" + Key;
      }
      L = ME->getBase()->IgnoreParens();
    }
    if (Key.empty())
      return std::nullopt;
    const auto *DRE = dyn_cast<DeclRefExpr>(L);
    const auto *VD = DRE ? dyn_cast<VarDecl>(DRE->getDecl()) : nullptr;
    if (!isLocal(VD))
      return std::nullopt;
    Root = VD;
    return llvm::utohexstr(uintptr_t(VD)) + Key;
  }

  /// The current value of an integer lvalue.
  Term evalLValue(const Expr *L) {
    L = L->IgnoreParens();
    if (const auto *OVE = dyn_cast<OpaqueValueExpr>(L))
      return evalLValue(OVE->getSourceExpr());
    if (const auto *DRE = dyn_cast<DeclRefExpr>(L)) {
      if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl()))
        if (auto V = intVar(VD)) {
          addRange(*V, VD->getType());
          return Term::var(*V);
        }
    } else if (isa<MemberExpr>(L) &&
               L->getType()->isIntegralOrEnumerationType()) {
      const VarDecl *Root = nullptr;
      if (auto K = pathKey(L, Root)) {
        auto [It, New] = Paths.try_emplace(*K, 0);
        if (New)
          It->second = newVar(L->getType(), Root, /*Path=*/true);
        addRange(It->second, L->getType());
        return Term::var(It->second);
      }
    }
    return rangeTemp(L, L->getType());
  }

  Term evalInt(const Expr *E) {
    E = E->IgnoreParens();
    QualType Ty = E->getType();
    if (const auto *OVE = dyn_cast<OpaqueValueExpr>(E)) {
      // An opaque value is the program's own expression, evaluated (and
      // checked for overflow) like any other.
      llvm::SaveAndRestore<bool> NotStrict(Strict, false);
      return evalInt(OVE->getSourceExpr());
    }
    if (const auto *MSE = dyn_cast<MaterializeSequenceExpr>(E))
      return evalInt(MSE->getWrappedExpr());
    if (const auto *AE = dyn_cast<AssumptionExpr>(E))
      return evalInt(AE->getWrappedExpr());
    if (const auto *FE = dyn_cast<FullExpr>(E); FE && !isa<ConstantExpr>(E))
      return evalInt(FE->getSubExpr());
    if (!Ty->isIntegralOrEnumerationType())
      return {};
    if (!Strict || isLeaf(E))
      if (auto C = constant(E))
        return Term::cst(*C);
    if (const auto *CE = dyn_cast<CastExpr>(E)) {
      switch (CE->getCastKind()) {
      case CK_LValueToRValue:
        return evalLValue(CE->getSubExpr());
      case CK_IntegralCast:
      case CK_NoOp:
        if (CE->getSubExpr()->getType()->isIntegralOrEnumerationType()) {
          Term T = evalInt(CE->getSubExpr());
          if (T.Known && fits(T, Ty))
            return T;
        }
        return rangeTemp(E, Ty);
      default:
        return rangeTemp(E, Ty);
      }
    }
    if (isa<DeclRefExpr, MemberExpr>(E) && E->isGLValue())
      return evalLValue(E);
    if (const auto *UO = dyn_cast<UnaryOperator>(E)) {
      switch (UO->getOpcode()) {
      case UO_Plus:
        return evalInt(UO->getSubExpr());
      case UO_Minus: {
        Term T = negConst(evalInt(UO->getSubExpr()));
        return T.Known ? checked(T, Ty, E) : rangeTemp(E, Ty);
      }
      case UO_PreInc:
      case UO_PreDec:
        return evalLValue(UO->getSubExpr());
      case UO_PostInc:
      case UO_PostDec:
        if (ExactIncs.count(UO))
          return addTerms(evalLValue(UO->getSubExpr()),
                          Term::cst(UO->isIncrementOp() ? -1 : 1));
        return rangeTemp(E, Ty);
      default:
        return rangeTemp(E, Ty);
      }
    }
    if (const auto *BO = dyn_cast<BinaryOperator>(E)) {
      switch (BO->getOpcode()) {
      case BO_Comma:
        return evalInt(BO->getRHS());
      case BO_Assign:
        if (const auto *DRE =
                dyn_cast<DeclRefExpr>(BO->getLHS()->IgnoreParens()))
          if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl());
              VD && intVar(VD))
            return evalLValue(DRE);
        return rangeTemp(E, Ty);
      case BO_Sub:
        if (BO->getLHS()->getType()->isPointerType() &&
            BO->getRHS()->getType()->isPointerType())
          return ptrDiff(BO);
        [[fallthrough]];
      default:
        return binop(BO->getOpcode(), evalInt(BO->getLHS()),
                     evalInt(BO->getRHS()), Ty, E);
      }
    }
    return rangeTemp(E, Ty);
  }

  Term binop(BinaryOperatorKind Op, Term L, Term R, QualType Ty,
             const Expr *Key) {
    switch (Op) {
    case BO_Add:
    case BO_AddAssign:
      return checked(addTerms(L, R), Ty, Key);
    case BO_Sub:
    case BO_SubAssign: {
      Term T;
      if (R.isConst())
        T = addTerms(L, Term::cst(-R.C));
      else if (L.Known && R.Known && L.V == R.V && L.S == R.S)
        T = Term::cst(L.C - R.C);
      return checked(T, Ty, Key);
    }
    case BO_Mul:
    case BO_MulAssign:
      if (L.isConst())
        std::swap(L, R);
      if (R.isConst() && R.C == 0)
        return Term::cst(0);
      return checked(R.isConst() ? scaleTerm(L, R.C) : Term(), Ty, Key);
    case BO_Rem:
    case BO_RemAssign: {
      // 0 <= x % y < y when x >= 0 and y > 0; -y < x % y < y when only y > 0.
      VarId T = tempFor(Key, Ty);
      addRange(T, Ty);
      if (proveLE(Term::cst(1), R, 0)) {
        assertLE(Term::var(T), R, -1);
        if (proveLE(Term::cst(0), L, 0)) {
          assertLE(Term::cst(0), Term::var(T), 0);
          assertLE(Term::var(T), L, 0);
        }
      }
      return Term::var(T);
    }
    case BO_And:
    case BO_AndAssign: {
      // x & m is in [0, m] when m >= 0, and at most x when x >= 0 too.
      VarId T = tempFor(Key, Ty);
      addRange(T, Ty);
      for (Term M : {L, R})
        if (proveLE(Term::cst(0), M, 0)) {
          assertLE(Term::cst(0), Term::var(T), 0);
          assertLE(Term::var(T), M, 0);
        }
      return Term::var(T);
    }
    case BO_Div:
    case BO_DivAssign:
    case BO_Shr:
    case BO_ShrAssign: {
      // x / c and x >> c are in [0, x] for x >= 0 and c > 0 (c >= 0 for >>).
      VarId T = tempFor(Key, Ty);
      addRange(T, Ty);
      bool Div = Op == BO_Div || Op == BO_DivAssign;
      if (proveLE(Term::cst(0), L, 0) &&
          proveLE(Term::cst(Div ? 1 : 0), R, 0)) {
        assertLE(Term::cst(0), Term::var(T), 0);
        assertLE(Term::var(T), L, 0);
        if (Div && R.isConst() && L.Known && L.V != Zero)
          if (auto U = St->ub(L.V)) {
            int64_t M;
            if (!mulOv(*U, L.S, M) && !addOv(M, L.C, M))
              assertLE(Term::var(T), Term::cst(floorDiv(M, R.C)), 0);
          }
      }
      return Term::var(T);
    }
    case BO_LT:
    case BO_GT:
    case BO_LE:
    case BO_GE:
    case BO_EQ:
    case BO_NE:
    case BO_LAnd:
    case BO_LOr: {
      VarId T = tempFor(Key, Ty);
      St->addLE(Zero, T, 0);
      St->addLE(T, Zero, 1);
      return Term::var(T);
    }
    default:
      return rangeTemp(Key, Ty);
    }
  }

  //===--- Pointers
  //--------------------------------------------------------===//

  int64_t sizeOf(QualType T) const {
    if (T.isNull() || T->isIncompleteType() || T->isFunctionType() ||
        T->isSizelessType() || T->isVoidType() || !T->isConstantSizeType())
      return 0;
    return Ctx.getTypeSizeInChars(T).getQuantity();
  }
  int64_t pointeeSize(QualType PtrTy) const {
    const auto *PT = PtrTy->getAs<PointerType>();
    return PT ? sizeOf(PT->getPointeeType()) : 0;
  }

  std::string text(const Expr *E) const {
    const SourceManager &SM = Ctx.getSourceManager();
    // A count field named by an attribute is an implicit member access with
    // no location of its own: spell it from its base.
    if (const auto *ME = dyn_cast<MemberExpr>(E->IgnoreParenImpCasts());
        ME && ME->getMemberLoc().isInvalid())
      return text(ME->getBase()) + (ME->isArrow() ? "->" : ".") +
             ME->getMemberDecl()->getNameAsString();
    SourceRange R = E->getSourceRange();
    if (R.isValid() && !R.getBegin().isMacroID() && !R.getEnd().isMacroID()) {
      StringRef T = Lexer::getSourceText(CharSourceRange::getTokenRange(R), SM,
                                         S.getLangOpts());
      if (!T.empty() && T.size() < 60)
        return T.str();
    }
    std::string Out;
    llvm::raw_string_ostream OS(Out);
    E->printPretty(OS, nullptr, Ctx.getPrintingPolicy());
    return Out;
  }

  PtrVal arrayVal(const Expr *A) {
    PtrVal P;
    if (const auto *DRE = dyn_cast<DeclRefExpr>(A))
      if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl()))
        if (const auto *VAT = dyn_cast<VariableArrayType>(VD->getType())) {
          auto It = GhostCnt.find(VD);
          int64_t Es = sizeOf(VAT->getElementType());
          if (It == GhostCnt.end() || !Es)
            return P;
          P.Known = true;
          P.Off = Term::cst(0);
          P.Cnt = Term{true, It->second, Es, 0};
          P.CountText = text(VAT->getSizeExpr());
          P.CountElem = Es;
          return P;
        }
    const ConstantArrayType *CAT = Ctx.getAsConstantArrayType(A->getType());
    if (!CAT)
      return P;
    int64_t Es = sizeOf(CAT->getElementType());
    uint64_t N = CAT->getZExtSize();
    if (!Es || N > uint64_t(Big) / uint64_t(Es))
      return P;
    P.Known = true;
    P.Off = Term::cst(0);
    P.Cnt = Term::cst(int64_t(N) * Es);
    P.CountText = std::to_string(N);
    P.CountElem = Es;
    return P;
  }

  PtrVal addrOf(const Expr *L) {
    L = L->IgnoreParens();
    PtrVal P;
    if (const auto *ASE = dyn_cast<ArraySubscriptExpr>(L)) {
      if (!ASE->getBase()->getType()->isPointerTypeWithBounds())
        return P;
      P = evalPtr(ASE->getBase());
      P.Off = addTerms(
          P.Off, scaleTerm(evalInt(ASE->getIdx()), sizeOf(ASE->getType())));
      P.Known = P.Known && P.Off.Known;
      return P;
    }
    if (const auto *UO = dyn_cast<UnaryOperator>(L);
        UO && UO->getOpcode() == UO_Deref) {
      if (isWidePtr(UO->getSubExpr()->getType()))
        return evalPtr(UO->getSubExpr());
      return P;
    }
    // A variable, field or compound literal: its own extent, the narrowest
    // bounds the address can have.
    if (isa<DeclRefExpr, MemberExpr, CompoundLiteralExpr>(L)) {
      if (const auto *DRE = dyn_cast<DeclRefExpr>(L);
          DRE && !isa<VarDecl>(DRE->getDecl()))
        return P;
      if (int64_t Sz = sizeOf(L->getType())) {
        P.Known = true;
        P.Off = Term::cst(0);
        P.Cnt = Term::cst(Sz);
        P.CountText = "1";
        P.CountElem = Sz;
      }
    }
    return P;
  }

  PtrVal readPtrVar(const VarDecl *VD) {
    PtrVal P;
    auto It = St->Unit.find(VD);
    if (It == St->Unit.end())
      return P;
    int64_t U = It->second;
    auto Read = [&](VarId G) {
      auto Lo = St->lb(G), Hi = St->ub(G);
      int64_t C;
      if (Lo && Hi && *Lo == *Hi && !mulOv(*Lo, U, C))
        return Term::cst(C);
      return Term{true, G, U, 0};
    };
    P.Known = true;
    P.Off = Read(ghost(GhostOff, VD));
    P.Cnt = Read(ghost(GhostCnt, VD));
    P.CountElem = U;
    return P;
  }

  /// The value an expression reads, through parentheses, no-op casts and
  /// opaque values.
  static const Expr *valueOf(const Expr *E) {
    while (true) {
      E = E->IgnoreParens();
      if (const auto *OVE = dyn_cast<OpaqueValueExpr>(E))
        E = OVE->getSourceExpr();
      else if (const auto *CE = dyn_cast<CastExpr>(E);
               CE && (CE->getCastKind() == CK_NoOp ||
                      CE->getCastKind() == CK_BitCast ||
                      CE->getCastKind() == CK_LValueToRValue ||
                      CE->getCastKind() == CK_BoundsSafetyPointerCast))
        E = CE->getSubExpr();
      else
        return E;
    }
  }
  /// A and B read the same value: one opaque value (evaluated once), or the
  /// same variable within one expression.
  bool sameValue(const Expr *A, const Expr *B) const {
    auto Outer = [](const Expr *E) {
      while (true) {
        E = E->IgnoreParens();
        const auto *CE = dyn_cast<CastExpr>(E);
        if (!CE ||
            (CE->getCastKind() != CK_NoOp && CE->getCastKind() != CK_BitCast &&
             CE->getCastKind() != CK_BoundsSafetyPointerCast))
          return E;
        E = CE->getSubExpr();
      }
    };
    const Expr *OA = Outer(A), *OB = Outer(B);
    if (OA == OB && isa<OpaqueValueExpr>(OA))
      return true;
    A = valueOf(A);
    B = valueOf(B);
    const auto *DA = dyn_cast<DeclRefExpr>(A), *DB = dyn_cast<DeclRefExpr>(B);
    return DA && DB && DA->getDecl() == DB->getDecl() &&
           isa<VarDecl>(DA->getDecl());
  }
  /// Where pointer A points, in bytes from where pointer B points: 0 for the
  /// same value, a field's offset for '&B->field' or B->array decayed.
  std::optional<int64_t> relPos(const Expr *A, const Expr *B) {
    if (sameValue(A, B))
      return 0;
    A = A->IgnoreParens();
    while (const auto *CE = dyn_cast<CastExpr>(A)) {
      if (CE->getCastKind() == CK_ArrayToPointerDecay)
        break;
      if (CE->getCastKind() != CK_NoOp && CE->getCastKind() != CK_BitCast &&
          CE->getCastKind() != CK_BoundsSafetyPointerCast)
        return std::nullopt;
      A = CE->getSubExpr()->IgnoreParens();
    }
    const Expr *L = nullptr;
    if (const auto *CE = dyn_cast<CastExpr>(A);
        CE && CE->getCastKind() == CK_ArrayToPointerDecay)
      L = CE->getSubExpr();
    else if (const auto *UO = dyn_cast<UnaryOperator>(A);
             UO && UO->getOpcode() == UO_AddrOf)
      L = UO->getSubExpr();
    const auto *ME = L ? dyn_cast<MemberExpr>(L->IgnoreParens()) : nullptr;
    if (!ME || !ME->isArrow() || !sameValue(ME->getBase(), B))
      return std::nullopt;
    const auto *FD = dyn_cast<FieldDecl>(ME->getMemberDecl());
    if (!FD || FD->isBitField())
      return std::nullopt;
    return int64_t(Ctx.getFieldOffset(FD) / Ctx.getCharWidth());
  }

  PtrVal promotion(const BoundsSafetyPointerPromotionExpr *PPE) {
    PtrVal P;
    const Expr *Ptr = PPE->getPointer();
    const Expr *Upper = PPE->getUpperBound();
    if (!Upper)
      return P;
    Upper = Upper->IgnoreParenImpCasts();
    // The upper bound of another pointer B, which this one points into: a
    // flexible array member, whose struct's bounds end where its count does.
    if (const auto *GB = dyn_cast<GetBoundExpr>(Upper)) {
      if (GB->getBoundKind() != GetBoundExpr::BK_Upper)
        return P;
      const Expr *B = GB->getSubExpr();
      const Expr *BPtr = B;
      if (const auto *BP =
              dyn_cast<BoundsSafetyPointerPromotionExpr>(B->IgnoreParens()))
        BPtr = BP->getPointer();
      PtrVal Q = evalPtr(B);
      auto R = relPos(Ptr, BPtr);
      if (!Q.Known || !R || !Q.Off.isConst())
        return P;
      P.Known = true;
      P.Off = Term::cst(0);
      P.Cnt = addTerms(Q.Cnt, Term::cst(-Q.Off.C - *R));
      P.Known = P.Cnt.Known;
      if (Q.CountOff == *R) {
        P.CountText = Q.CountText;
        P.CountElem = Q.CountElem;
      }
      return P;
    }
    const auto *BO = dyn_cast<BinaryOperator>(Upper);
    if (!BO || BO->getOpcode() != BO_Add ||
        !BO->getLHS()->getType()->isPointerType())
      return P;
    int64_t Es = pointeeSize(BO->getLHS()->getType());
    auto R = relPos(BO->getLHS(), Ptr);
    if (!Es || !R)
      return P;
    Term N = evalInt(BO->getRHS());
    if (!N.Known)
      return P;
    // A count is never negative: every assignment and call that sets one
    // checks it.
    assertLE(Term::cst(0), N, 0);
    P.Off = Term::cst(0);
    P.Cnt = addTerms(scaleTerm(N, Es), Term::cst(*R));
    P.Known = P.Cnt.Known;
    const Expr *CountE = BO->getRHS()->IgnoreParenImpCasts();
    if (const auto *AE = dyn_cast<AssumptionExpr>(CountE))
      CountE = AE->getWrappedExpr()->IgnoreParenImpCasts();
    if (const auto *OVE = dyn_cast<OpaqueValueExpr>(CountE))
      CountE = OVE->getSourceExpr()->IgnoreParenImpCasts();
    P.CountText = text(CountE);
    P.CountElem = Es;
    P.CountOff = *R;
    return P;
  }

  PtrVal evalPtr(const Expr *E) {
    E = E->IgnoreParens();
    PtrVal P;
    if (const auto *OVE = dyn_cast<OpaqueValueExpr>(E)) {
      P = evalPtr(OVE->getSourceExpr());
      P.Root = OVE;
      return P;
    }
    if (const auto *MSE = dyn_cast<MaterializeSequenceExpr>(E))
      return evalPtr(MSE->getWrappedExpr());
    if (const auto *FE = dyn_cast<FullExpr>(E))
      return evalPtr(FE->getSubExpr());
    if (const auto *PPE = dyn_cast<BoundsSafetyPointerPromotionExpr>(E))
      return promotion(PPE);
    if (const auto *CE = dyn_cast<CastExpr>(E)) {
      switch (CE->getCastKind()) {
      case CK_ArrayToPointerDecay:
        return arrayVal(CE->getSubExpr()->IgnoreParens());
      case CK_NullToPointer:
        P.Null = true;
        return P;
      case CK_LValueToRValue:
        if (const auto *DRE =
                dyn_cast<DeclRefExpr>(CE->getSubExpr()->IgnoreParens()))
          if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl());
              VD && isPtrVar(VD))
            return readPtrVar(VD);
        return P;
      case CK_BitCast:
      case CK_NoOp:
      case CK_BoundsSafetyPointerCast:
        if (isWidePtr(CE->getSubExpr()->getType()) ||
            isa<BoundsSafetyPointerPromotionExpr>(
                CE->getSubExpr()->IgnoreParens()))
          return evalPtr(CE->getSubExpr());
        return P;
      default:
        return P;
      }
    }
    if (const auto *UO = dyn_cast<UnaryOperator>(E)) {
      if (UO->getOpcode() == UO_AddrOf)
        return addrOf(UO->getSubExpr());
      if (UO->getOpcode() == UO_PreInc || UO->getOpcode() == UO_PreDec)
        if (const auto *DRE =
                dyn_cast<DeclRefExpr>(UO->getSubExpr()->IgnoreParens()))
          if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl());
              VD && isPtrVar(VD))
            return readPtrVar(VD);
      return P;
    }
    if (const auto *BO = dyn_cast<BinaryOperator>(E)) {
      if (BO->getOpcode() == BO_Comma)
        return evalPtr(BO->getRHS());
      if (BO->getOpcode() == BO_Assign) {
        if (const auto *DRE =
                dyn_cast<DeclRefExpr>(BO->getLHS()->IgnoreParens()))
          if (const auto *VD = dyn_cast<VarDecl>(DRE->getDecl());
              VD && isPtrVar(VD))
            return readPtrVar(VD);
        return P;
      }
      if (BO->getOpcode() == BO_Add || BO->getOpcode() == BO_Sub) {
        bool LPtr = BO->getLHS()->getType()->isPointerType();
        const Expr *PtrE = LPtr ? BO->getLHS() : BO->getRHS();
        const Expr *IntE = LPtr ? BO->getRHS() : BO->getLHS();
        P = evalPtr(PtrE);
        P.Root = nullptr;
        Term I = evalInt(IntE);
        if (BO->getOpcode() == BO_Sub)
          I = negConst(I);
        P.Off = addTerms(P.Off, scaleTerm(I, pointeeSize(PtrE->getType())));
        P.Known = P.Known && P.Off.Known;
        return P;
      }
    }
    return P;
  }

  /// One end of a pointer comparison in a bounds check: a position in bytes
  /// from the lower bound of the value Root.
  Term position(const Expr *E, const Expr *&Root) {
    while (true) {
      E = E->IgnoreParens();
      const auto *CE = dyn_cast<CastExpr>(E);
      if (!CE ||
          (CE->getCastKind() != CK_BoundsSafetyPointerCast &&
           CE->getCastKind() != CK_BitCast && CE->getCastKind() != CK_NoOp))
        break;
      E = CE->getSubExpr();
    }
    if (const auto *GB = dyn_cast<GetBoundExpr>(E)) {
      PtrVal P = evalPtr(GB->getSubExpr());
      Root = P.Root;
      if (!P.Known)
        return {};
      return GB->getBoundKind() == GetBoundExpr::BK_Upper ? P.Cnt
                                                          : Term::cst(0);
    }
    PtrVal P = evalPtr(E);
    Root = P.Root;
    return P.Known ? P.Off : Term();
  }

  Term ptrDiff(const BinaryOperator *BO) {
    const Expr *RA = nullptr, *RB = nullptr;
    Term A = position(BO->getLHS(), RA), B = position(BO->getRHS(), RB);
    int64_t Es = pointeeSize(BO->getLHS()->getType());
    if (!RA || RA != RB || !Es || !A.Known || !B.Known)
      return rangeTemp(BO, BO->getType());
    Term Diff;
    if (B.isConst())
      Diff = addTerms(A, Term::cst(-B.C));
    else if (A.V == B.V && A.S == B.S)
      Diff = Term::cst(A.C - B.C);
    if (!Diff.Known || Diff.S % Es || Diff.C % Es)
      return rangeTemp(BO, BO->getType());
    Diff.S = Diff.V == Zero ? 1 : Diff.S / Es;
    Diff.C /= Es;
    return Diff;
  }

  //===--- Conditions
  //------------------------------------------------------===//

  /// Records what E being Truth says.
  void assume(const Expr *E, bool Truth) {
    E = E->IgnoreParens();
    if (const auto *CE = dyn_cast<ImplicitCastExpr>(E);
        CE &&
        (CE->getCastKind() == CK_IntegralToBoolean ||
         CE->getCastKind() == CK_IntegralCast || CE->getCastKind() == CK_NoOp))
      if (CE->getSubExpr()->getType()->isIntegralOrEnumerationType() &&
          (CE->getCastKind() == CK_IntegralToBoolean ||
           CE->getType()->isBooleanType() ||
           Ctx.getIntWidth(CE->getType()) >=
               Ctx.getIntWidth(CE->getSubExpr()->getType())))
        return assume(CE->getSubExpr(), Truth);
    if (const auto *UO = dyn_cast<UnaryOperator>(E);
        UO && UO->getOpcode() == UO_LNot)
      return assume(UO->getSubExpr(), !Truth);
    if (const auto *BO = dyn_cast<BinaryOperator>(E)) {
      BinaryOperatorKind Op = BO->getOpcode();
      if (Op == BO_LAnd || Op == BO_LOr) {
        if ((Op == BO_LAnd) == Truth) {
          assume(BO->getLHS(), Truth);
          assume(BO->getRHS(), Truth);
        }
        return;
      }
      if (Op == BO_Comma)
        return assume(BO->getRHS(), Truth);
      if (BO->isComparisonOp()) {
        if (!BO->getLHS()->getType()->isIntegralOrEnumerationType() ||
            !BO->getRHS()->getType()->isIntegralOrEnumerationType())
          return;
        Term L = evalInt(BO->getLHS()), R = evalInt(BO->getRHS());
        if (!Truth)
          Op = BinaryOperator::negateComparisonOp(Op);
        switch (Op) {
        case BO_LT:
          return assertLE(L, R, -1);
        case BO_LE:
          return assertLE(L, R, 0);
        case BO_GT:
          return assertLE(R, L, -1);
        case BO_GE:
          return assertLE(R, L, 0);
        case BO_EQ:
          assertLE(L, R, 0);
          return assertLE(R, L, 0);
        case BO_NE:
          return assumeNE(L, R);
        default:
          return;
        }
      }
    }
    if (!E->getType()->isIntegralOrEnumerationType())
      return;
    Term T = evalInt(E);
    if (Truth)
      assumeNE(T, Term::cst(0));
    else {
      assertLE(T, Term::cst(0), 0);
      assertLE(Term::cst(0), T, 0);
    }
  }
  void assumeNE(Term L, Term R) {
    if (!L.Known || !R.Known)
      return;
    if (L.isConst())
      std::swap(L, R);
    if (!R.isConst() || L.V == Zero || L.S != 1)
      return;
    if (auto Lo = St->lb(L.V); Lo && *Lo + L.C == R.C)
      assertLE(R, L, -1);
    if (auto Hi = St->ub(L.V); Hi && *Hi + L.C == R.C)
      assertLE(L, R, -1);
  }

  /// The bounds check E (a BoundsCheckExpr condition) holds.
  bool proveCond(const Expr *E) {
    E = E->IgnoreParens();
    if (const auto *CE = dyn_cast<ImplicitCastExpr>(E);
        CE && (CE->getCastKind() == CK_IntegralToBoolean ||
               CE->getCastKind() == CK_IntegralCast))
      return proveCond(CE->getSubExpr());
    if (const auto *BO = dyn_cast<BinaryOperator>(E)) {
      if (BO->getOpcode() == BO_LAnd)
        return proveCond(BO->getLHS()) && proveCond(BO->getRHS());
      if (BO->getOpcode() == BO_LOr)
        return proveCond(BO->getLHS()) || proveCond(BO->getRHS());
      if (!BO->isRelationalOp() && BO->getOpcode() != BO_EQ)
        return false;
      Term L, R;
      if (BO->getLHS()->getType()->isPointerType()) {
        const Expr *RL = nullptr, *RR = nullptr;
        L = position(BO->getLHS(), RL);
        R = position(BO->getRHS(), RR);
        if (!RL || RL != RR)
          return false;
      } else {
        L = evalInt(BO->getLHS());
        R = evalInt(BO->getRHS());
      }
      switch (BO->getOpcode()) {
      case BO_LT:
        return proveLE(L, R, -1);
      case BO_LE:
        return proveLE(L, R, 0);
      case BO_GT:
        return proveLE(R, L, -1);
      case BO_GE:
        return proveLE(R, L, 0);
      case BO_EQ:
        return proveLE(L, R, 0) && proveLE(R, L, 0);
      default:
        return false;
      }
    }
    if (auto C = constant(E))
      return *C != 0;
    return false;
  }

  //===--- Transfer
  //--------------------------------------------------------===//

  void killPaths(llvm::function_ref<bool(const VarInfo &)> Pred) {
    for (auto &[K, V] : Paths)
      if (Pred(Vars[V]))
        St->kill(V);
  }
  void killRooted(const VarDecl *VD) {
    killPaths([&](const VarInfo &I) { return I.Root == VD; });
  }
  /// A store of type T through memory.
  void killStore(QualType T) {
    T = T.getCanonicalType();
    if (InUnsafeCode || !T->isScalarType() ||
        Ctx.getTypeSize(T) == Ctx.getCharWidth())
      return killPaths([](const VarInfo &) { return true; });
    uint64_t Sz = Ctx.getTypeSize(T);
    killPaths([&](const VarInfo &I) { return Ctx.getTypeSize(I.Ty) == Sz; });
  }

  void assignInt(VarId X, QualType Ty, Term T) {
    if (T.Known && T.V == X && T.S == 1) {
      St->shift(X, T.C);
      return;
    }
    St->kill(X);
    if (T.Known && (T.S == 1 || T.V == Zero))
      assertEq(X, T);
    addRange(X, Ty);
  }

  void assignPtr(const VarDecl *VD, PtrVal P) {
    VarId GO = ghost(GhostOff, VD), GC = ghost(GhostCnt, VD);
    auto Old = St->Unit.find(VD);
    // p = p + k: shift the offset, keep the count.
    if (P.Known && Old != St->Unit.end() && P.Off.V == GO &&
        P.Off.S == Old->second && P.Off.C % Old->second == 0 && P.Cnt.V == GC &&
        P.Cnt.S == Old->second && P.Cnt.C == 0) {
      St->shift(GO, P.Off.C / Old->second);
      return;
    }
    St->kill(GO);
    St->kill(GC);
    St->Unit.erase(VD);
    if (!P.Known || P.Null || P.Off.V == GO || P.Off.V == GC || P.Cnt.V == GO ||
        P.Cnt.V == GC)
      return;
    int64_t U = 0;
    for (int64_t Cand : {pointeeSize(VD->getType()), int64_t(1)}) {
      if (Cand <= 0)
        continue;
      auto Ok = [&](Term T) {
        return T.C % Cand == 0 && (T.V == Zero || T.S == Cand);
      };
      if (Ok(P.Off) && Ok(P.Cnt)) {
        U = Cand;
        break;
      }
    }
    if (!U)
      return;
    auto Div = [&](Term T) {
      return T.V == Zero ? Term::cst(T.C / U) : Term::var(T.V, T.C / U);
    };
    assertEq(GO, Div(P.Off));
    assertEq(GC, Div(P.Cnt));
    St->Unit[VD] = U;
  }

  const VarDecl *localDecl(const Expr *L) {
    const auto *DRE = dyn_cast<DeclRefExpr>(L->IgnoreParens());
    return DRE ? dyn_cast<VarDecl>(DRE->getDecl()) : nullptr;
  }

  void transfer(const Stmt *St0) {
    const auto *E = dyn_cast<Expr>(St0);
    if (const auto *DS = dyn_cast<DeclStmt>(St0)) {
      for (const Decl *Dc : DS->decls()) {
        const auto *VD = dyn_cast<VarDecl>(Dc);
        if (!VD)
          continue;
        killRooted(VD);
        // A VLA written in the declaration (not through a typedef, whose size
        // was taken earlier) holds the size it has now, at least 1 (Safe C
        // traps a size below 1).
        if (const auto *VAT = dyn_cast<VariableArrayType>(VD->getType())) {
          VarId G = ghost(GhostCnt, VD);
          St->kill(G);
          Term N = evalInt(VAT->getSizeExpr());
          if (N.Known && (N.S == 1 || N.V == Zero))
            assertEq(G, N);
          St->addLE(Zero, G, -1);
          continue;
        }
        if (auto X = intVar(VD))
          assignInt(*X, VD->getType(),
                    VD->getInit() ? evalInt(VD->getInit()) : Term());
        else if (isPtrVar(VD))
          assignPtr(VD, VD->getInit() ? evalPtr(VD->getInit()) : PtrVal());
      }
      return;
    }
    if (isa<GCCAsmStmt, MSAsmStmt>(St0))
      return killPaths([](const VarInfo &) { return true; });
    if (!E)
      return;
    if (isa<CallExpr>(E))
      return killPaths([](const VarInfo &) { return true; });
    if (const auto *BO = dyn_cast<BinaryOperator>(E);
        BO && BO->isAssignmentOp()) {
      const Expr *LHS = BO->getLHS()->IgnoreParens();
      const VarDecl *VD = localDecl(LHS);
      if (VD)
        killRooted(VD);
      if (auto X = VD ? intVar(VD) : std::nullopt) {
        Term T;
        if (BO->getOpcode() == BO_Assign)
          T = evalInt(BO->getRHS());
        else {
          const auto *CAO = cast<CompoundAssignOperator>(BO);
          Term L = Term::var(*X);
          if (Ctx.hasSameUnqualifiedType(CAO->getComputationLHSType(),
                                         VD->getType()) ||
              fits(L, CAO->getComputationLHSType()))
            T = binop(BO->getOpcode(), L, evalInt(BO->getRHS()),
                      CAO->getComputationResultType(), BO);
          if (T.Known && !fits(T, VD->getType()))
            T = Term();
        }
        assignInt(*X, VD->getType(), T);
        return;
      }
      if (VD && isPtrVar(VD)) {
        PtrVal P;
        if (BO->getOpcode() == BO_Assign)
          P = evalPtr(BO->getRHS());
        else if (BO->getOpcode() == BO_AddAssign ||
                 BO->getOpcode() == BO_SubAssign) {
          P = readPtrVar(VD);
          Term I = evalInt(BO->getRHS());
          if (BO->getOpcode() == BO_SubAssign)
            I = negConst(I);
          P.Off = addTerms(P.Off, scaleTerm(I, pointeeSize(VD->getType())));
          P.Known = P.Known && P.Off.Known;
        }
        assignPtr(VD, P);
        return;
      }
      if (!VD)
        killStore(LHS->getType());
      return;
    }
    if (const auto *UO = dyn_cast<UnaryOperator>(E);
        UO && UO->isIncrementDecrementOp()) {
      const Expr *Sub = UO->getSubExpr()->IgnoreParens();
      const VarDecl *VD = localDecl(Sub);
      int64_t K = UO->isIncrementOp() ? 1 : -1;
      if (auto X = VD ? intVar(VD) : std::nullopt) {
        Term New = addTerms(Term::var(*X), Term::cst(K));
        if (exactArith(VD->getType()) || fits(New, VD->getType())) {
          St->shift(*X, K);
          if (UO->isPostfix())
            ExactIncs.insert(UO);
        } else {
          St->kill(*X);
          addRange(*X, VD->getType());
        }
        return;
      }
      if (VD && isPtrVar(VD)) {
        PtrVal P = readPtrVar(VD);
        P.Off = addTerms(P.Off, Term::cst(K * pointeeSize(VD->getType())));
        P.Known = P.Known && P.Off.Known && pointeeSize(VD->getType());
        assignPtr(VD, P);
        return;
      }
      if (VD)
        killRooted(VD);
      else
        killStore(Sub->getType());
    }
  }

  void edge(const CFGBlock *B, unsigned SuccIdx, const CFGBlock *Succ) {
    const Stmt *T = B->getTerminatorStmt();
    if (const auto *SS = dyn_cast_or_null<SwitchStmt>(T)) {
      const auto *CS = dyn_cast_or_null<CaseStmt>(Succ->getLabel());
      if (!CS || CS->getRHS() || !SS->getCond())
        return;
      auto K = constant(CS->getLHS());
      if (!K)
        return;
      Term X = evalInt(SS->getCond());
      assertLE(X, Term::cst(*K), 0);
      assertLE(Term::cst(*K), X, 0);
      return;
    }
    if (B->succ_size() != 2)
      return;
    const Stmt *Cond = B->getTerminatorCondition(/*StripParens=*/false);
    if (const auto *CE = dyn_cast_or_null<Expr>(Cond))
      assume(CE, SuccIdx == 0);
  }

  //===--- Obligations
  //-----------------------------------------------------===//

  /// [Off + A, Off + A + Size) lies in [0, Cnt).
  bool inBounds(const PtrVal &P, Term A, int64_t Size, Failure &F) {
    F.P = P;
    F.BoundsKnown = P.Known && !P.Null;
    if (!F.BoundsKnown)
      return false;
    Term Pos = addTerms(P.Off, A);
    F.LowerFails = !proveLE(Term::cst(0), Pos, 0);
    F.UpperFails = !proveLE(Pos, P.Cnt, -Size);
    return !F.LowerFails && !F.UpperFails;
  }

  bool prove(const Obligation &O, Failure &F) {
    const Expr *E = O.E;
    switch (O.Kind) {
    case OblKind::Subscript: {
      const auto *ASE = cast<ArraySubscriptExpr>(E);
      int64_t Es = sizeOf(ASE->getType());
      F.Index = ASE->getIdx();
      if (!Es)
        return false;
      Term I = scaleTerm(evalInt(ASE->getIdx()), Es);
      PtrVal P = evalPtr(ASE->getBase());
      if (!I.Known) {
        F.P = P;
        F.BoundsKnown = P.Known;
        F.LowerFails = F.UpperFails = true;
        return false;
      }
      return inBounds(P, I, Es, F);
    }
    case OblKind::Deref:
    case OblKind::Member:
    case OblKind::ToSingle: {
      const Expr *Ptr =
          O.Kind == OblKind::Deref    ? cast<UnaryOperator>(E)->getSubExpr()
          : O.Kind == OblKind::Member ? cast<MemberExpr>(E)->getBase()
                                      : cast<CastExpr>(E)->getSubExpr();
      PtrVal P = evalPtr(Ptr);
      if (O.Kind == OblKind::ToSingle && P.Null)
        return true;
      int64_t Sz = pointeeSize(Ptr->getType());
      return inBounds(P, Term::cst(0), Sz ? Sz : 1, F);
    }
    case OblKind::ToIndexable: {
      PtrVal P = evalPtr(cast<CastExpr>(E)->getSubExpr());
      return P.Null || (P.Known && proveLE(Term::cst(0), P.Off, 0));
    }
    case OblKind::IndexableArith: {
      if (const auto *UO = dyn_cast<UnaryOperator>(E))
        return UO->isIncrementOp();
      const auto *BO = cast<BinaryOperator>(E);
      const Expr *IntE = BO->getLHS()->getType()->isPointerType()
                             ? BO->getRHS()
                             : BO->getLHS();
      Term I = evalInt(IntE);
      bool Sub = BO->getOpcode() == BO_Sub || BO->getOpcode() == BO_SubAssign;
      return Sub ? proveLE(I, Term::cst(0), 0) : proveLE(Term::cst(0), I, 0);
    }
    case OblKind::BoundsCheck: {
      llvm::SaveAndRestore<bool> InCheck(Strict, true);
      return proveCond(cast<BoundsCheckExpr>(E)->getCond());
    }
    case OblKind::Ctype: {
      Term T = evalInt(cast<CallExpr>(E)->getArg(0));
      return proveLE(Term::cst(-1), T, 0) && proveLE(T, Term::cst(255), 0);
    }
    case OblKind::TermFromIndexable:
      return literalHoldsTerminator(cast<TerminatedByFromIndexableExpr>(E));
    case OblKind::FlexCount:
    case OblKind::TermStep:
    case OblKind::TermAssign:
      return false;
    }
    return false;
  }

  /// A string literal, from its start, holds its terminator: its last element
  /// is 0 and nothing can write it. Covers a literal passed where the header
  /// asks for a terminated string (printf's format on glibc and musl).
  bool literalHoldsTerminator(const TerminatedByFromIndexableExpr *E) const {
    if (E->getPointerToTerminator())
      return false;
    const auto *VTT = E->getType()->getAs<ValueTerminatedType>();
    if (!VTT || VTT->getTerminatorValue(Ctx) != 0)
      return false;
    const Expr *P = E->getPointer();
    while (true) {
      P = P->IgnoreParens();
      if (const auto *OVE = dyn_cast<OpaqueValueExpr>(P))
        P = OVE->getSourceExpr();
      else if (const auto *PPE = dyn_cast<BoundsSafetyPointerPromotionExpr>(P))
        P = PPE->getPointer();
      else if (const auto *CE = dyn_cast<CastExpr>(P);
               CE && (CE->getCastKind() == CK_NoOp ||
                      CE->getCastKind() == CK_BoundsSafetyPointerCast ||
                      CE->getCastKind() == CK_ArrayToPointerDecay))
        P = CE->getSubExpr();
      else
        break;
    }
    const auto *SL = dyn_cast<StringLiteral>(P);
    return SL && Ctx.hasSameUnqualifiedType(
                     SL->getType()->getAsArrayTypeUnsafe()->getElementType(),
                     E->getType()->getPointeeType());
  }

  void checkAt(const Stmt *Elt) {
    auto It = Triggers.find(Elt);
    if (It == Triggers.end())
      return;
    for (unsigned Idx : It->second) {
      const Obligation &O = Col.Obls[Idx];
      bool Proven = true;
      Failure F;
      if (St->Live) {
        State Saved = *St;
        size_t NTemps = UsedTemps.size();
        Proven = prove(O, F);
        *St = std::move(Saved);
        UsedTemps.resize(NTemps);
      }
      auto [VIt, New] = Verdict.try_emplace(O.E, Proven);
      if (!New)
        VIt->second = VIt->second && Proven;
      if (!Proven && !Failures.count(O.E))
        Failures[O.E] = F;
    }
  }

  void runBlock(const CFGBlock *B, bool Check) {
    ExactIncs.clear();
    for (const CFGElement &El : *B) {
      auto CS = El.getAs<CFGStmt>();
      if (!CS)
        continue;
      const Stmt *Elt = CS->getStmt();
      InUnsafeCode = S.isInSafeCUnsafeRegion(Elt->getBeginLoc());
      if (Check)
        checkAt(Elt);
      if (St->Live)
        transfer(Elt);
      dropTemps();
    }
  }

  void entryFacts() {
    // Contracts (preconditions) will add their facts here.
    for (const ParmVarDecl *P : getParams())
      if (auto X = intVar(P))
        addRange(*X, P->getType());
  }
  ArrayRef<ParmVarDecl *> getParams() const {
    if (const auto *FD = dyn_cast<FunctionDecl>(D))
      return FD->parameters();
    if (const auto *BD = dyn_cast<BlockDecl>(D))
      return BD->parameters();
    return {};
  }

  void report(const Obligation &O, const Failure &F);
  void record();
};

void Analyzer::run() {
  Col.walk(D->getBody(), nullptr);
  if (Col.Obls.empty())
    return;
  for (unsigned I = 0; I < Col.Obls.size(); ++I) {
    const Obligation &O = Col.Obls[I];
    const Stmt *T =
        (O.Kind == OblKind::BoundsCheck || O.Kind == OblKind::FlexCount)
            ? triggerOf(O.E)
            : O.E;
    Triggers[T].push_back(I);
  }
  if (!G) {
    record();
    return;
  }

  // Reverse post-order, so a block's forward predecessors come first.
  std::vector<const CFGBlock *> RPO;
  llvm::DenseMap<const CFGBlock *, unsigned> Index;
  {
    llvm::DenseSet<const CFGBlock *> Seen;
    llvm::SmallVector<std::pair<const CFGBlock *, unsigned>, 32> Stack;
    Stack.push_back({&G->getEntry(), 0});
    Seen.insert(&G->getEntry());
    std::vector<const CFGBlock *> Post;
    while (!Stack.empty()) {
      auto &[B, I] = Stack.back();
      if (I < B->succ_size()) {
        const CFGBlock *Succ = *(B->succ_begin() + I++);
        if (Succ && Seen.insert(Succ).second)
          Stack.push_back({Succ, 0});
        continue;
      }
      Post.push_back(B);
      Stack.pop_back();
    }
    RPO.assign(Post.rbegin(), Post.rend());
    for (unsigned I = 0; I < RPO.size(); ++I)
      Index[RPO[I]] = I;
  }

  llvm::DenseMap<const CFGBlock *, State> In;
  State Entry;
  Entry.Live = true;
  St = &Entry;
  entryFacts();
  In[&G->getEntry()] = Entry;

  // Iterate to a fixed point, widening at loop heads.
  llvm::DenseMap<const CFGBlock *, unsigned> Visits;
  std::set<unsigned> Work{0};
  bool GaveUp = false;
  while (!Work.empty()) {
    unsigned BI = *Work.begin();
    Work.erase(Work.begin());
    const CFGBlock *B = RPO[BI];
    if (++Visits[B] > 40) {
      GaveUp = true;
      break;
    }
    State Cur = In[B];
    St = &Cur;
    if (Cur.Live)
      runBlock(B, /*Check=*/false);
    unsigned SI = 0;
    for (const CFGBlock::AdjacentBlock &Adj : B->succs()) {
      const CFGBlock *Succ = Adj.getReachableBlock();
      unsigned Idx = SI++;
      if (!Succ || !Index.count(Succ))
        continue;
      State Out = Cur;
      St = &Out;
      if (Out.Live)
        edge(B, Idx, Succ);
      dropTemps();
      State &Old = In[Succ];
      State New = Old;
      joinInto(New, Out);
      if (Index[Succ] <= BI)
        widen(New, Old);
      if (!(New == Old)) {
        Old = std::move(New);
        Work.insert(Index[Succ]);
      }
    }
  }

  if (!GaveUp) {
    for (const CFGBlock *B : *G) {
      State Cur = In.lookup(B);
      St = &Cur;
      runBlock(B, /*Check=*/true);
    }
  }
  record();
}

static bool isLibcDecl(const SourceManager &SM, const FunctionDecl *FD) {
  if (!FD)
    return false;
  SourceLocation L = FD->getLocation();
  if (SM.isInSystemHeader(L))
    return true;
  return llvm::sys::path::filename(SM.getFilename(SM.getSpellingLoc(L))) ==
         "safec.h";
}

void Analyzer::report(const Obligation &O, const Failure &F) {
  const Expr *E = O.E;
  SourceLocation Loc = E->getExprLoc();
  auto Note = [&](StringRef Key) { return S.SafeCDiag(Loc, Key); };
  switch (O.Kind) {
  case OblKind::Subscript: {
    const auto *ASE = cast<ArraySubscriptExpr>(E);
    std::string I = text(ASE->getIdx()->IgnoreImpCasts());
    std::string Base = text(ASE->getBase()->IgnoreImpCasts());
    int64_t Es = sizeOf(ASE->getType());
    const PtrVal &P = F.P;
    if (F.BoundsKnown && !P.CountText.empty() && P.CountElem == Es &&
        P.CountOff == 0 && P.Off.isConst() && P.Off.C == 0) {
      const std::string &N = P.CountText;
      bool Num = llvm::all_of(N, llvm::isDigit);
      std::string Cond, Check;
      if (F.LowerFails && F.UpperFails) {
        Cond = "0 <= " + I + " && " + I + " < " + N;
        Check = "if (" + I + " < 0 || " + I + " >= " + N + ") return -1;";
      } else if (F.LowerFails) {
        Cond = I + " >= 0";
        Check = "if (" + I + " < 0) return -1;";
      } else {
        Cond = I + " < " + N;
        Check = "if (" + I + " >= " + N + ") return -1;";
      }
      S.SafeCDiag(Loc, "bounds-subscript")
          << Cond << text(ASE)
          << (" ('" + Base + "' holds " + (Num ? N : "'" + N + "'") +
              (N == "1" ? " element)" : " elements)"));
      const Expr *Idx = ASE->getIdx()->IgnoreParenImpCasts();
      const auto *DRE = dyn_cast<DeclRefExpr>(Idx);
      if (DRE && isa<ParmVarDecl>(DRE->getDecl()))
        Note("bounds-note-param") << I << Check << Base;
      else
        Note("bounds-note-check") << Check;
      return;
    }
    S.SafeCDiag(Loc, "bounds-subscript-unknown")
        << text(ASE) << Base << (F.BoundsKnown ? 1 : 0);
    Note(F.BoundsKnown ? "bounds-note-offset" : "bounds-note-unknown");
    return;
  }
  case OblKind::Deref:
  case OblKind::Member:
  case OblKind::ToSingle: {
    const Expr *Ptr =
        O.Kind == OblKind::Deref    ? cast<UnaryOperator>(E)->getSubExpr()
        : O.Kind == OblKind::Member ? cast<MemberExpr>(E)->getBase()
                                    : cast<CastExpr>(E)->getSubExpr();
    StringRef Key = O.Kind == OblKind::Deref    ? "bounds-deref"
                    : O.Kind == OblKind::Member ? "bounds-member"
                                                : "bounds-single";
    if (O.Kind == OblKind::ToSingle)
      Loc = Ptr->getExprLoc();
    S.SafeCDiag(Loc, Key) << text(O.Kind == OblKind::ToSingle ? Ptr : E)
                          << text(Ptr->IgnoreImpCasts())
                          << (F.BoundsKnown ? 1 : 0);
    Note(F.BoundsKnown ? "bounds-note-offset" : "bounds-note-unknown");
    return;
  }
  case OblKind::ToIndexable:
  case OblKind::IndexableArith:
    S.SafeCDiag(Loc, "bounds-indexable") << text(E);
    return;
  case OblKind::BoundsCheck: {
    const Stmt *Guard = triggerOf(E);
    if (const auto *CE = dyn_cast<CallExpr>(Guard)) {
      const FunctionDecl *FD = CE->getDirectCallee();
      Loc = CE->getExprLoc();
      S.SafeCDiag(Loc, "bounds-call")
          << (isLibcDecl(Ctx.getSourceManager(), FD) ? 1 : 0)
          << (FD ? FD->getName() : StringRef("this function"));
      Note("bounds-note-call");
      return;
    }
    if (const auto *GE = dyn_cast<Expr>(Guard))
      Loc = GE->getExprLoc();
    S.SafeCDiag(Loc, "bounds-count-assign");
    Note("bounds-note-count-assign");
    return;
  }
  case OblKind::Ctype: {
    const auto *CE = cast<CallExpr>(E);
    std::string Arg = text(CE->getArg(0)->IgnoreImpCasts());
    S.SafeCDiag(Loc, "bounds-ctype") << CE->getDirectCallee()->getName();
    Note("bounds-note-ctype") << Arg;
    return;
  }
  case OblKind::FlexCount:
    if (const auto *GE = dyn_cast<Expr>(triggerOf(E)))
      Loc = GE->getExprLoc();
    S.SafeCDiag(Loc, "bounds-flex");
    return;
  case OblKind::TermStep:
    S.SafeCDiag(Loc, "bounds-term-step") << text(E);
    return;
  case OblKind::TermAssign:
    S.SafeCDiag(Loc, "bounds-term-assign") << text(E);
    return;
  case OblKind::TermFromIndexable:
    S.SafeCDiag(Loc, "bounds-term-from");
    return;
  }
}

void Analyzer::record() {
  const SourceManager &SM = Ctx.getSourceManager();
  llvm::DenseSet<const Expr *> Done;
  for (const Obligation &O : Col.Obls) {
    if (!Done.insert(O.E).second)
      continue;
    auto It = Verdict.find(O.E);
    if (It != Verdict.end() && It->second) {
      if (!SafeCBoundsDropProofs)
        Ctx.SafeCBoundsVerdicts[O.E] = ASTContext::SafeCBoundsVerdict::Proven;
      continue;
    }
    // Unproven: an error, or in __unsafe code (where the error is not shown)
    // a run-time check.
    Ctx.SafeCBoundsVerdicts[O.E] = ASTContext::SafeCBoundsVerdict::Runtime;
    if (SM.isInSystemHeader(O.E->getExprLoc()))
      continue;
    report(O, Failures.lookup(O.E));
  }
}

} // namespace

void clang::checkSafeCStaticBounds(Sema &S, const Decl *D,
                                   AnalysisDeclContext &AC) {
  if (!D->getBody())
    return;
  // Without a CFG nothing is proven: every obligation is reported.
  Analyzer(S, D, AC.getCFG()).run();
}
