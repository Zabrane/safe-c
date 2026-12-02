//===- SafeCIndexChecks.cpp - Bounds checks as index compares -------------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// A run of bounds check branches with nothing between them that touches
// memory or has an effect (a "chain") passes only if every compare in it
// holds, so the compares can be replaced together by any set that implies
// them all. For an access 'R + a + i*s', with lower bound 'R + l' and upper
// bound 'R + u' (or 'R + u + n*s'), where the bounds' GEPs are inbounds and
// so describe real addresses, the compares
//
//   R + a + i*s <=u R + u      (upper)
//   R + l <=u R + a + i*s      (lower)
//   R + a + i*s <=u R + b + i*s, a <= b   (overflow: the access does not wrap)
//
// all hold when lo <= i <= hi (signed), with lo = ceil((l - a) / s) and
// hi = floor((u - a) / s): then 'a + i*s' as a plain integer lies in [l, u],
// so the address computed modulo 2^64 is that integer and nothing wraps. The
// first upper compare becomes 'i <= hi', the first lower one 'i >= lo', and
// the rest become true. Before, an index whose offset wrapped around onto an
// in-bounds element passed; now it traps. Nothing that trapped passes.
//
// Every step fails safe: a compare or chain whose shape is not recognized
// keeps its checks unchanged.
//
//===----------------------------------------------------------------------===//

#include "llvm/Transforms/Scalar/SafeCIndexChecks.h"
#include "llvm/ADT/MapVector.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/ADT/Statistic.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Operator.h"
#include "llvm/IR/PatternMatch.h"
#include "llvm/Support/CommandLine.h"
#include "llvm/Transforms/Utils/Local.h"

using namespace llvm;
using namespace PatternMatch;

#define DEBUG_TYPE "safec-index-checks"

static cl::opt<bool>
    Enabled("safec-index-checks", cl::init(true), cl::Hidden,
            cl::desc("Rewrite Safe C pointer bounds checks as index compares"));

STATISTIC(NumRewritten, "Pointer bounds compares replaced by index compares");
STATISTIC(NumImplied, "Pointer bounds compares implied by index compares");
STATISTIC(NumNoWrap, "Checked accesses given inbounds nuw");

// Offsets are worked out in twice the pointer width, so 'u - a' and the
// rounding cannot overflow.
static constexpr unsigned WideBits = 128;
static constexpr unsigned MaxChain = 16;
static constexpr unsigned MaxGEPDepth = 16;

namespace {
/// A pointer as Root + Off + Var * Scale, from its chain of GEPs.
struct Addr {
  Value *Root = nullptr;
  APInt Off, Scale;
  Value *Var = nullptr;
  bool InBounds = true;
};

enum class FactKind { Upper, Lower, Order };

/// What one compare (in its passing sense) says about an index Idx of Root
/// scaled by Scale. Upper: A + Idx*Scale <= B (+ N*Scale). Lower:
/// B <= A + Idx*Scale. Order: both sides are the access, at offsets A <= B.
struct Fact {
  FactKind Kind;
  unsigned Leaf;
  Value *Root, *Idx;
  APInt Scale, A, B;
  Value *N = nullptr;
  unsigned NShift = 0;                   // N counts units of Scale >> NShift
  Value *Access[2] = {nullptr, nullptr}; // the access-side pointers
};

/// A group of checks replaced by 'Lo <= Idx <= Hi'.
struct Rewritten {
  Value *Idx;
  bool NonNegative; // Lo >= 0
  CondBrInst *Br[2];
  APInt CMin, CMax; // access offsets known to lie between the bounds
  SmallVector<Value *, 4> Access;
};

/// One operand of a check branch's 'or' (traps when true) or 'and' (passes
/// when true) of compares.
struct Leaf {
  CondBrInst *Br;
  Value *Cond;
  bool TrapOnTrue;
  Value *New = nullptr; // the replacement, in the same sense as Cond
  bool Replaced = false;
};
} // namespace

static bool decompose(const DataLayout &DL, Value *V, Addr &A) {
  unsigned BW = DL.getIndexTypeSizeInBits(V->getType());
  A.Off = APInt(BW, 0);
  A.Scale = APInt(BW, 0);
  for (unsigned Depth = 0; auto *GEP = dyn_cast<GEPOperator>(V); ++Depth) {
    if (Depth == MaxGEPDepth || GEP->getPointerOperandType()->isVectorTy())
      return false;
    SmallMapVector<Value *, APInt, 4> Vars;
    APInt C(BW, 0);
    if (!GEP->collectOffset(DL, BW, Vars, C))
      return false;
    A.Off += C;
    for (auto &[Var, S] : Vars) {
      if (A.Var || Var->getType()->getScalarSizeInBits() != BW)
        return false;
      A.Var = Var;
      A.Scale = S;
    }
    A.InBounds &= GEP->isInBounds();
    V = GEP->getPointerOperand();
  }
  A.Root = V;
  return !A.Var || A.Scale.isStrictlyPositive();
}

static APInt wide(const APInt &V) { return V.sext(WideBits); }

/// The bounds-safety compares clang emits carry an "annotation" naming the
/// check; user-written compares do not, and are left alone.
static bool isBoundsCheck(const Instruction *I) {
  const MDNode *MD = I->getMetadata(LLVMContext::MD_annotation);
  if (!MD)
    return false;
  return any_of(MD->operands(), [](const MDOperand &Op) {
    auto *S = dyn_cast<MDString>(Op.get());
    return S && S->getString().starts_with("bounds-safety");
  });
}

static bool isTrapBlock(const BasicBlock *BB) {
  for (unsigned Steps = 0; BB && Steps != 4; ++Steps) {
    if (isa<UnreachableInst>(BB->getTerminator()))
      return true;
    BB = BB->getUniqueSuccessor();
  }
  return false;
}

/// The successor index that traps, if the block ends in a check branch.
static std::optional<unsigned> trapSuccessor(const BasicBlock *BB) {
  auto *Br = dyn_cast<CondBrInst>(BB->getTerminator());
  if (!Br)
    return std::nullopt;
  bool T0 = isTrapBlock(Br->getSuccessor(0));
  bool T1 = isTrapBlock(Br->getSuccessor(1));
  if (T0 == T1)
    return std::nullopt;
  return T0 ? 0 : 1;
}

/// Nothing in the block can observe or change state, so running it with some
/// of the chain's checks already strengthened is not visible.
static bool isQuiet(const BasicBlock *BB) {
  if (isa<PHINode>(BB->front()))
    return false;
  return all_of(make_range(BB->begin(), BB->getTerminator()->getIterator()),
                [](const Instruction &I) {
                  return !I.mayReadOrWriteMemory() && !I.mayHaveSideEffects();
                });
}

static void collectLeaves(Value *V, bool IsOr, SmallVectorImpl<Value *> &Out) {
  Value *L, *R;
  bool Match = IsOr ? match(V, m_LogicalOr(m_Value(L), m_Value(R)))
                    : match(V, m_LogicalAnd(m_Value(L), m_Value(R)));
  if (Match && V->hasOneUse()) {
    collectLeaves(L, IsOr, Out);
    collectLeaves(R, IsOr, Out);
    return;
  }
  Out.push_back(V);
}

/// The fact a compare states when it passes, if it has a known shape.
static std::optional<Fact> classify(const DataLayout &DL, const Leaf &Lf,
                                    unsigned Index) {
  auto *Cmp = dyn_cast<ICmpInst>(Lf.Cond);
  if (!Cmp || !Cmp->getOperand(0)->getType()->isPointerTy() ||
      !isBoundsCheck(Cmp))
    return std::nullopt;
  ICmpInst::Predicate P = Cmp->getPredicate();
  if (Lf.TrapOnTrue)
    P = ICmpInst::getInversePredicate(P);
  Value *X = Cmp->getOperand(0), *Y = Cmp->getOperand(1);
  // Normalize to 'X <=u Y' or 'X <u Y'.
  if (P == ICmpInst::ICMP_UGE || P == ICmpInst::ICMP_UGT) {
    std::swap(X, Y);
    P = ICmpInst::getSwappedPredicate(P);
  }
  if (P != ICmpInst::ICMP_ULE && P != ICmpInst::ICMP_ULT)
    return std::nullopt;
  bool Strict = P == ICmpInst::ICMP_ULT;

  Addr AX, AY;
  if (!decompose(DL, X, AX) || !decompose(DL, Y, AY) || AX.Root != AY.Root)
    return std::nullopt;
  APInt One(WideBits, 1);
  Fact F;
  F.Leaf = Index;
  F.Root = AX.Root;
  if (AX.Var && AY.Var && AX.Var == AY.Var) {
    if (AX.Scale != AY.Scale)
      return std::nullopt;
    F.Kind = FactKind::Order;
    F.Access[0] = X;
    F.Access[1] = Y;
    F.Idx = AX.Var;
    F.Scale = wide(AX.Scale);
    F.A = wide(AX.Off);
    F.B = wide(AY.Off);
    if (Strict ? F.A.sge(F.B) : F.A.sgt(F.B))
      return std::nullopt;
    return F;
  }
  // The bound side must be a real address: every GEP inbounds. Only an upper
  // bound may have a run-time part (the count).
  if (AX.Var) {
    if (!AY.InBounds || AY.Var == AX.Var)
      return std::nullopt;
    // A count in smaller units than the index (a byte size against 8-byte
    // elements) is scaled down by a shift; other ratios are not handled.
    unsigned NShift = 0;
    if (AY.Var) {
      if (AX.Scale.urem(AY.Scale) != 0)
        return std::nullopt;
      APInt K = AX.Scale.udiv(AY.Scale);
      if (!K.isPowerOf2())
        return std::nullopt;
      NShift = K.logBase2();
    }
    F.Kind = FactKind::Upper;
    F.Access[0] = X;
    F.Idx = AX.Var;
    F.Scale = wide(AX.Scale);
    F.A = wide(AX.Off) + (Strict ? One : APInt(WideBits, 0));
    F.B = wide(AY.Off);
    F.N = AY.Var;
    F.NShift = NShift;
    return F;
  }
  if (AY.Var) {
    if (!AX.InBounds || AX.Var)
      return std::nullopt;
    F.Kind = FactKind::Lower;
    F.Access[0] = Y;
    F.Idx = AY.Var;
    F.Scale = wide(AY.Scale);
    F.A = wide(AY.Off);
    F.B = wide(AX.Off) + (Strict ? One : APInt(WideBits, 0));
    return F;
  }
  return std::nullopt;
}

static APInt floorDiv(const APInt &A, const APInt &B) {
  return APIntOps::RoundingSDiv(A, B, APInt::Rounding::DOWN);
}
static APInt ceilDiv(const APInt &A, const APInt &B) {
  return APIntOps::RoundingSDiv(A, B, APInt::Rounding::UP);
}

/// Decides the facts of one index (same Root, Idx and Scale) in a chain:
/// sets the replacement of each leaf they came from, or nothing.
static std::optional<Rewritten> decide(ArrayRef<Fact> Facts,
                                       MutableArrayRef<Leaf> Leaves) {
  const Fact *FirstUpper = nullptr, *FirstLower = nullptr;
  unsigned NumUpper = 0;
  Value *N = nullptr;
  unsigned NShift = 0;
  std::optional<APInt> Lo, Hi, CMin, CMax;
  for (const Fact &F : Facts) {
    if (F.Kind == FactKind::Lower) {
      APInt L = ceilDiv(F.B - F.A, F.Scale);
      Lo = Lo ? APIntOps::smax(*Lo, L) : L;
      CMin = CMin ? APIntOps::smin(*CMin, F.A) : F.A;
      if (!FirstLower || F.Leaf < FirstLower->Leaf)
        FirstLower = &F;
    } else if (F.Kind == FactKind::Upper) {
      ++NumUpper;
      APInt H = floorDiv(F.B - F.A, F.Scale);
      if (F.N) {
        N = F.N;
        NShift = F.NShift;
        Hi = H;
      } else {
        Hi = Hi ? APIntOps::smin(*Hi, H) : H;
      }
      CMax = CMax ? APIntOps::smax(*CMax, F.A) : F.A;
      if (!FirstUpper || F.Leaf < FirstUpper->Leaf)
        FirstUpper = &F;
    }
  }
  if (!FirstUpper || !FirstLower)
    return std::nullopt;
  // With a run-time count the check is 'i <= n + k'. The add cannot wrap: n
  // scales to the offset of a real address, and objects are far smaller
  // than 2^63 bytes (the same argument as Safe C's constant-offset GEPs),
  // so |n| stays far from the i64 limits while |k| is small.
  if (N && (NumUpper != 1 || !Hi->isSignedIntN(32)))
    return std::nullopt;
  if (!Lo->isSignedIntN(64) || !Hi->isSignedIntN(64))
    return std::nullopt;
  if (!N && Lo->sgt(*Hi))
    return std::nullopt; // always traps; leave it to the original checks

  Value *Idx = FirstUpper->Idx;
  unsigned BW = Idx->getType()->getScalarSizeInBits();
  auto Build = [&](const Fact &F, ICmpInst::Predicate P, Value *RHS) {
    Leaf &Lf = Leaves[F.Leaf];
    IRBuilder<> B(Lf.Br);
    if (Lf.TrapOnTrue)
      P = ICmpInst::getInversePredicate(P);
    Lf.New = B.CreateICmp(P, Idx, RHS, "safec.idx");
    if (auto *I = dyn_cast<Instruction>(Lf.New))
      I->copyMetadata(*cast<Instruction>(Lf.Cond),
                      {LLVMContext::MD_annotation});
    Lf.Replaced = true;
  };
  ConstantInt *LoC = ConstantInt::get(Idx->getContext(), Lo->trunc(BW));
  if (N) {
    // 'i <= floor(n / 2^NShift) + k' implies 'i*s <= n*(s >> NShift) + k*s',
    // as floor(n / 2^NShift) * 2^NShift <= n; the shift is signed, so a
    // negative count stays negative and traps.
    IRBuilder<> B(Leaves[FirstUpper->Leaf].Br);
    Value *Bound = N;
    if (NShift)
      Bound = B.CreateAShr(N, NShift, "safec.count");
    if (Hi->isZero()) {
      Build(*FirstUpper, ICmpInst::ICMP_SLE, Bound);
    } else {
      // 'i < n + (k + 1)', so the common 'i < n' needs no add.
      int64_t K1 = Hi->getSExtValue() + 1;
      if (K1)
        Bound = B.CreateAdd(Bound, ConstantInt::get(N->getType(), K1),
                            "safec.count");
      Build(*FirstUpper, ICmpInst::ICMP_SLT, Bound);
    }
  } else
    Build(*FirstUpper, ICmpInst::ICMP_SLE,
          ConstantInt::get(Idx->getContext(), Hi->trunc(BW)));
  Build(*FirstLower, ICmpInst::ICMP_SGE, LoC);
  NumRewritten += 2;
  Rewritten R{Idx,
              !Lo->isNegative(),
              {Leaves[FirstUpper->Leaf].Br, Leaves[FirstLower->Leaf].Br},
              *CMin,
              *CMax,
              {}};

  for (const Fact &F : Facts) {
    if (&F == FirstUpper || &F == FirstLower)
      continue;
    // Every offset in [CMin, CMax] is an address between the bounds.
    if (F.Kind == FactKind::Order && (F.A.slt(*CMin) || F.B.sgt(*CMax)))
      continue;
    Leaf &Lf = Leaves[F.Leaf];
    if (Lf.Replaced)
      continue;
    Lf.New = ConstantInt::getBool(Idx->getContext(), !Lf.TrapOnTrue);
    Lf.Replaced = true;
    ++NumImplied;
  }
  for (const Fact &F : Facts)
    for (Value *A : F.Access)
      if (A)
        R.Access.push_back(A);
  return R;
}

/// Once the index compares dominate every use of an access 'Base + Idx*s',
/// the access is in bounds wherever it is used, so it may say so: with
/// 'inbounds nuw', InstCombine folds 'Base + Idx*s == null' (Safe C's
/// null check on the element) to 'Base == null', which is loop-invariant or
/// already known. The flags are poison only where the checks would have
/// trapped, and no use is reachable there.
static void markInBounds(const DataLayout &DL, const Rewritten &R,
                         DominatorTree &DT) {
  if (!R.NonNegative)
    return;
  auto PassEdge = [](CondBrInst *Br) {
    unsigned T = *trapSuccessor(Br->getParent());
    return BasicBlockEdge(Br->getParent(), Br->getSuccessor(1 - T));
  };
  BasicBlockEdge E0 = PassEdge(R.Br[0]), E1 = PassEdge(R.Br[1]);
  SmallPtrSet<Value *, 4> Done;
  for (Value *V : R.Access) {
    auto *GEP = dyn_cast<GetElementPtrInst>(V);
    if (!GEP || !Done.insert(GEP).second ||
        GEP->getNoWrapFlags() ==
            (GEPNoWrapFlags::inBounds() | GEPNoWrapFlags::noUnsignedWrap()))
      continue;
    // Only the plain 'Base + Idx*s' shape, with Base a real address and the
    // access at an offset the checks keep between the bounds.
    Addr Base, Full;
    if (GEP->getNumIndices() != 1 || GEP->getOperand(1) != R.Idx ||
        !decompose(DL, GEP->getPointerOperand(), Base) || Base.Var ||
        !Base.InBounds || Base.Off.isNegative() || !decompose(DL, GEP, Full) ||
        Full.Var != R.Idx || wide(Full.Off).slt(R.CMin) ||
        wide(Full.Off).sgt(R.CMax))
      continue;
    if (!all_of(GEP->uses(), [&](const Use &U) {
          return DT.dominates(E0, U) && DT.dominates(E1, U);
        }))
      continue;
    GEP->setNoWrapFlags(GEPNoWrapFlags::inBounds() |
                        GEPNoWrapFlags::noUnsignedWrap());
    ++NumNoWrap;
  }
}

PreservedAnalyses SafeCIndexChecksPass::run(Function &F,
                                            FunctionAnalysisManager &FAM) {
  if (!Enabled)
    return PreservedAnalyses::all();
  const DataLayout &DL = F.getDataLayout();
  SmallPtrSet<BasicBlock *, 32> Seen;
  SmallVector<WeakTrackingVH, 16> Dead;
  SmallVector<Rewritten, 8> Done;
  bool Changed = false;

  for (BasicBlock &Start : F) {
    if (Seen.contains(&Start) || !trapSuccessor(&Start))
      continue;
    // Walk back to the head of the chain this block is in.
    BasicBlock *Head = &Start;
    for (unsigned Steps = 0; Steps != MaxChain; ++Steps) {
      BasicBlock *Pred = Head->getSinglePredecessor();
      if (!Pred || Seen.contains(Pred) || !isQuiet(Head))
        break;
      std::optional<unsigned> T = trapSuccessor(Pred);
      if (!T || Pred->getTerminator()->getSuccessor(1 - *T) != Head)
        break;
      Head = Pred;
    }
    SmallVector<BasicBlock *, 8> Chain{Head};
    Seen.insert(Head);
    while (Chain.size() != MaxChain) {
      BasicBlock *Last = Chain.back();
      BasicBlock *Next =
          Last->getTerminator()->getSuccessor(1 - *trapSuccessor(Last));
      if (Seen.contains(Next) || Next->getSinglePredecessor() != Last ||
          !trapSuccessor(Next) || !isQuiet(Next))
        break;
      Chain.push_back(Next);
      Seen.insert(Next);
    }

    SmallVector<Leaf, 16> Leaves;
    for (BasicBlock *BB : Chain) {
      auto *Br = cast<CondBrInst>(BB->getTerminator());
      bool TrapOnTrue = *trapSuccessor(BB) == 0;
      SmallVector<Value *, 4> Conds;
      collectLeaves(Br->getCondition(), /*IsOr=*/TrapOnTrue, Conds);
      for (Value *C : Conds)
        Leaves.push_back({Br, C, TrapOnTrue});
    }
    SmallVector<Fact, 16> Facts;
    for (unsigned I = 0; I != Leaves.size(); ++I)
      if (std::optional<Fact> Fc = classify(DL, Leaves[I], I))
        Facts.push_back(*Fc);
    if (Facts.size() < 2)
      continue;

    // Group by the index they constrain.
    SmallVector<SmallVector<Fact, 4>, 4> Groups;
    for (const Fact &Fc : Facts) {
      auto It = find_if(Groups, [&](const SmallVector<Fact, 4> &G) {
        return G[0].Root == Fc.Root && G[0].Idx == Fc.Idx &&
               G[0].Scale == Fc.Scale;
      });
      if (It == Groups.end())
        Groups.push_back({Fc});
      else
        It->push_back(Fc);
    }
    for (const SmallVector<Fact, 4> &G : Groups)
      if (std::optional<Rewritten> R = decide(G, Leaves))
        Done.push_back(std::move(*R));

    // Rebuild each branch condition that lost a leaf.
    for (BasicBlock *BB : Chain) {
      auto *Br = cast<CondBrInst>(BB->getTerminator());
      if (none_of(Leaves,
                  [&](const Leaf &L) { return L.Br == Br && L.Replaced; }))
        continue;
      IRBuilder<> B(Br);
      Value *Cond = nullptr;
      for (const Leaf &L : Leaves) {
        if (L.Br != Br)
          continue;
        Value *V = L.Replaced ? L.New : L.Cond;
        if (!Cond)
          Cond = V;
        else
          Cond = L.TrapOnTrue ? B.CreateLogicalOr(Cond, V)
                              : B.CreateLogicalAnd(Cond, V);
      }
      Dead.push_back(Br->getCondition());
      Br->setCondition(Cond);
      Changed = true;
    }
  }
  if (!Changed)
    return PreservedAnalyses::all();
  RecursivelyDeleteTriviallyDeadInstructionsPermissive(Dead);
  // After the old compares are gone, so they no longer count as uses that the
  // index compares do not dominate.
  DominatorTree &DT = FAM.getResult<DominatorTreeAnalysis>(F);
  for (const Rewritten &R : Done)
    markInBounds(DL, R, DT);
  PreservedAnalyses PA;
  PA.preserveSet<CFGAnalyses>();
  return PA;
}
