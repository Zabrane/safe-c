//===- SafeCOverlapFold.h - Drop Safe C overlap checks that cannot fail ---===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
/// \file
/// Safe C traps when the two ranges of a memcpy or a struct copy overlap. The
/// check compares both addresses as integers (ptrtoint), which keeps a local
/// in memory instead of registers. This pass drops the checks that cannot
/// fail: one side is a local whose address never escapes, and the other side
/// is not computed from it. It runs after inlining, so the temporaries an
/// inlined copy helper leaves behind can still reach registers.
///
//===----------------------------------------------------------------------===//

#ifndef LLVM_TRANSFORMS_SCALAR_SAFECOVERLAPFOLD_H
#define LLVM_TRANSFORMS_SCALAR_SAFECOVERLAPFOLD_H

#include "llvm/ADT/StringRef.h"
#include "llvm/IR/PassManager.h"

namespace llvm {

/// The metadata kind clang puts on the i1 that says a copy's two ranges are
/// apart. Its operands must contain the two compares
/// 'ptrtoint(P) + N <= ptrtoint(Q)' and 'ptrtoint(Q) + N <= ptrtoint(P)',
/// joined by 'or'.
inline constexpr StringLiteral SafeCOverlapMDName = "safec.overlap";

class SafeCOverlapFoldPass
    : public OptionalPassInfoMixin<SafeCOverlapFoldPass> {
public:
  LLVM_ABI PreservedAnalyses run(Function &F, FunctionAnalysisManager &);
};

} // namespace llvm

#endif // LLVM_TRANSFORMS_SCALAR_SAFECOVERLAPFOLD_H
