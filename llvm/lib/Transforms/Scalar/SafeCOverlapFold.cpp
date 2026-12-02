//===- SafeCOverlapFold.cpp - Drop Safe C overlap checks that cannot fail -===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// A local whose address never escapes the function (is never stored, passed
// to a call that may keep it, or turned into an integer other than by these
// checks) can only be reached through pointers computed from it. So a copy
// whose other side is not computed from that local cannot overlap it, and its
// check is replaced by 'true'. This matters for speed, not only size: the
// ptrtoint of the local keeps it in memory, and after inlining most of these
// locals are the by-value temporaries of wide pointers and copy helpers.
//
// Every step fails safe: a tagged check whose shape is not recognized, or a
// local with any capture this pass cannot account for, keeps its check.
//
//===----------------------------------------------------------------------===//

#include "llvm/Transforms/Scalar/SafeCOverlapFold.h"
#include "llvm/ADT/DenseMap.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/ADT/Statistic.h"
#include "llvm/Analysis/CaptureTracking.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/PatternMatch.h"
#include "llvm/Transforms/Utils/Local.h"

using namespace llvm;
using namespace PatternMatch;

#define DEBUG_TYPE "safec-overlap-fold"

STATISTIC(NumFolded, "Overlap checks that cannot fail, dropped");
STATISTIC(NumUnrecognized, "Tagged overlap checks whose shape was not matched");

// Not unlimited (0): in unreachable code a GEP may use itself, and the lookup
// would never end. Deep enough for the GEP chains that inlining leaves.
static constexpr unsigned MaxUnderlyingLookup = 1024;

namespace {
struct OverlapCheck {
  Instruction *Ok;
  Value *XI, *YI; // the two integer addresses
  Value *P, *Q;   // and the pointers they come from
  SmallVector<Instruction *, 4> Leaves;
};
} // namespace

static Value *addressOf(Value *V) {
  Value *Ptr;
  if (match(V, m_PtrToIntOrAddr(m_Value(Ptr))))
    return Ptr;
  return nullptr;
}

/// Matches 'X + N <= Y' where X and Y are integer addresses, returning X and Y
/// (the casts, not the pointers) and N.
static bool matchEndsBefore(Value *V, Value *&X, Value *&Y, Value *&N) {
  CmpPredicate Pred;
  Value *L, *R;
  if (!match(V, m_ICmp(Pred, m_Value(L), m_Value(R))))
    return false;
  if (Pred == ICmpInst::ICMP_UGE)
    std::swap(L, R);
  else if (Pred != ICmpInst::ICMP_ULE)
    return false;
  if (!addressOf(R))
    return false;
  Value *A, *B;
  if (!match(L, m_Add(m_Value(A), m_Value(B))))
    return false;
  // An add of two addresses is ambiguous about which one is N: give up.
  if (addressOf(A) && addressOf(B))
    return false;
  if (addressOf(B))
    std::swap(A, B);
  if (!addressOf(A))
    return false;
  X = A;
  Y = R;
  N = B;
  return true;
}

/// Ok is an 'or' of terms that must include 'ptrtoint(P) + N <= ptrtoint(Q)'
/// and 'ptrtoint(Q) + N <= ptrtoint(P)'. One of those two holds whenever the
/// ranges are apart, so the whole 'or' is then true whatever its other terms.
/// The shape is matched rather than trusted: a pass may have rewritten the
/// tagged instruction, and only this shape says what it computes.
static std::optional<OverlapCheck> matchCheck(Instruction *Ok) {
  OverlapCheck C{Ok, nullptr, nullptr, nullptr, nullptr, {}};
  SmallVector<Value *, 4> Work{Ok};
  while (!Work.empty()) {
    Value *V = Work.pop_back_val();
    Value *A, *B;
    if (match(V, m_LogicalOr(m_Value(A), m_Value(B)))) {
      Work.push_back(A);
      Work.push_back(B);
      continue;
    }
    if (auto *I = dyn_cast<Instruction>(V))
      C.Leaves.push_back(I);
  }
  for (Instruction *L1 : C.Leaves) {
    Value *X1, *Y1, *N1;
    if (!matchEndsBefore(L1, X1, Y1, N1))
      continue;
    for (Instruction *L2 : C.Leaves) {
      Value *X2, *Y2, *N2;
      if (L2 == L1 || !matchEndsBefore(L2, X2, Y2, N2))
        continue;
      if (X1 == Y2 && Y1 == X2 && N1 == N2) {
        C.XI = X1;
        C.YI = Y1;
        C.P = addressOf(X1);
        C.Q = addressOf(Y1);
        return C;
      }
    }
  }
  return std::nullopt;
}

namespace {
/// Reports whether a local's provenance may escape: whether some pointer not
/// computed from it in SSA (a load, a call result, an inttoptr) could still
/// be based on it. Two kinds of capture are allowed:
///  - The casts that only feed the compares of recognized checks. They turn
///    the address into a trap-or-continue bit and nothing else, no integer
///    the program can turn back into a pointer.
///  - Captures of the address alone, such as comparing it with another
///    pointer (the bounds checks do). Knowing where a local is does not give
///    a pointer the right to access it.
struct Tracker : CaptureTracker {
  const SmallPtrSetImpl<const Value *> &Own;
  bool Captured = false;
  Tracker(const SmallPtrSetImpl<const Value *> &Own) : Own(Own) {}
  void tooManyUses() override { Captured = true; }
  Action captured(const Use *U, UseCaptureInfo CI) override {
    if (Own.contains(U->getUser()))
      return ContinueIgnoringReturn;
    if (!capturesAnyProvenance(CI.UseCC))
      return Continue;
    Captured = true;
    return Stop;
  }
};
} // namespace

PreservedAnalyses SafeCOverlapFoldPass::run(Function &F,
                                            FunctionAnalysisManager &) {
  LLVMContext &Ctx = F.getContext();
  unsigned Kind = Ctx.getMDKindID(SafeCOverlapMDName);
  SmallVector<OverlapCheck, 8> Checks;
  for (Instruction &I : instructions(F)) {
    if (!I.getMetadata(Kind))
      continue;
    if (std::optional<OverlapCheck> C = matchCheck(&I))
      Checks.push_back(std::move(*C));
    else
      ++NumUnrecognized;
  }
  if (Checks.empty())
    return PreservedAnalyses::all();

  // A cast counts as part of the checks only if its integer reaches nothing
  // but their compares, directly or through an add (the 'X + N').
  SmallPtrSet<const Value *, 16> Leaves;
  for (const OverlapCheck &C : Checks)
    Leaves.insert_range(C.Leaves);
  auto IsLeaf = [&](const User *U) {
    return isa<ICmpInst>(U) && Leaves.contains(U);
  };
  auto OnlyCompared = [&](const Value *Cast) {
    return all_of(Cast->users(), [&](const User *U) {
      return IsLeaf(U) || (match(U, m_Add(m_Value(), m_Value())) &&
                           all_of(U->users(), IsLeaf));
    });
  };
  SmallPtrSet<const Value *, 16> Own;
  for (const OverlapCheck &C : Checks)
    for (Value *Cast : {C.XI, C.YI})
      if (OnlyCompared(Cast))
        Own.insert(Cast);

  DenseMap<const AllocaInst *, bool> Escapes;
  auto Escaped = [&](const AllocaInst *A) {
    auto [It, New] = Escapes.try_emplace(A, true);
    if (New) {
      Tracker T(Own);
      PointerMayBeCaptured(A, &T);
      It->second = T.Captured;
    }
    return It->second;
  };
  // P's object is a local nothing else can reach, and Other is not computed
  // from it.
  auto Apart = [&](Value *P, Value *Other) {
    const auto *A =
        dyn_cast<AllocaInst>(getUnderlyingObject(P, MaxUnderlyingLookup));
    if (!A || Escaped(A))
      return false;
    // Objects this cannot see through (loads, call results, arguments) cannot
    // be A, as no pointer to A was ever stored or passed on. But a lookup cut
    // short by the limit returns a pointer that may be computed from A without
    // being A, so any object that could be stripped further keeps the check.
    SmallVector<const Value *, 4> Objs;
    getUnderlyingObjects(Other, Objs, /*LI=*/nullptr, MaxUnderlyingLookup);
    return all_of(Objs, [&](const Value *O) {
      return O != A && getUnderlyingObject(O, 1) == O;
    });
  };

  // Decide every check before changing anything: folding one removes uses
  // and may delete instructions another check still refers to.
  SmallVector<Instruction *, 8> Folded;
  for (const OverlapCheck &C : Checks)
    if (Apart(C.P, C.Q) || Apart(C.Q, C.P))
      Folded.push_back(C.Ok);
  if (Folded.empty())
    return PreservedAnalyses::all();
  for (Instruction *Ok : Folded)
    Ok->replaceAllUsesWith(ConstantInt::getTrue(Ctx));
  NumFolded += Folded.size();
  // Handles taken only now: a WeakTrackingVH follows replaceAllUsesWith.
  SmallVector<WeakTrackingVH, 8> Dead(Folded.begin(), Folded.end());
  RecursivelyDeleteTriviallyDeadInstructionsPermissive(Dead);
  PreservedAnalyses PA;
  PA.preserveSet<CFGAnalyses>();
  return PA;
}
