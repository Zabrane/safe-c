//===- SafeCIndexChecks.h - Bounds checks as index compares ---*- C++ -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
/// \file
/// -fbounds-safety checks an access 'p + i' as pointer compares against the
/// bounds ('p + i + 1 <= upper', 'p + i <= p + i + 1', 'lower <= p + i'). The
/// GEP 'p + i' is computed before its checks, so it carries no 'nuw', and the
/// optimizer cannot turn the compares back into facts about 'i': a check that
/// is provably true ('i & 511' into 512 elements) stays. When the bounds are
/// the same object as the base ('lower == p', 'upper == p + n'), this pass
/// replaces the group of compares with the index compares 'i >= 0' and
/// 'i < n' (signed), which imply all of them. The new checks are never weaker;
/// they also trap on an index whose byte offset wraps around the address space
/// onto an in-bounds element, which the pointer compares let through.
///
//===----------------------------------------------------------------------===//

#ifndef LLVM_TRANSFORMS_SCALAR_SAFECINDEXCHECKS_H
#define LLVM_TRANSFORMS_SCALAR_SAFECINDEXCHECKS_H

#include "llvm/IR/PassManager.h"

namespace llvm {

class SafeCIndexChecksPass
    : public OptionalPassInfoMixin<SafeCIndexChecksPass> {
public:
  LLVM_ABI PreservedAnalyses run(Function &F, FunctionAnalysisManager &);
};

} // namespace llvm

#endif // LLVM_TRANSFORMS_SCALAR_SAFECINDEXCHECKS_H
