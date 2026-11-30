//===- SafeCTypes.h - what a Safe C type promises ---------------*- C++ -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
#ifndef LLVM_CLANG_AST_SAFECTYPES_H
#define LLVM_CLANG_AST_SAFECTYPES_H

#include "clang/AST/Type.h"
#include <string>
#include <utility>
#include <vector>

namespace clang {
class Expr;
class ValueDecl;
class VarDecl;
namespace safec {

/// The mark written on a pointer, without its "safec_": "owned", "static",
/// "unchecked"... Empty if there is none.
llvm::StringRef pointerKind(QualType T);

/// A variable any thread can change, with nothing to order the changes: a
/// data race waiting to happen, as Rust's 'static mut' is. Not one that is
/// '_Atomic', guarded by a lock, a lock itself, one per thread, or const.
bool sharedGlobal(const VarDecl *VD);

/// T (or its element type) is a struct or union holding an '_Atomic' or a
/// lock, at any depth: copying, assigning or clearing it whole touches those
/// without the atomic operations or the lock.
bool holdsSync(const ASTContext &Ctx, QualType T);

/// What a pointer type promises beyond its C type: its mark and its bounds.
std::string promise(QualType T);

/// Everything two files must agree on about a symbol they share.
std::string signature(const ValueDecl *VD);

/// The structs an interface points to whose contents this file sees, as
/// name and contents.
std::vector<std::pair<std::string, std::string>>
pointedStructs(const ValueDecl *VD);

/// E without parentheses, implicit casts and the opaque values bounds safety
/// wraps call arguments in.
const Expr *peel(const Expr *E);
/// What an argument is under every cast and every node bounds safety wraps
/// around it (promotions, checks, terminator conversions, the opaque values a
/// counted call evaluates once).
const Expr *peelBounds(const Expr *E);

/// The local a place is reached from ('l' in 'l->head->next'), or null.
const VarDecl *rootVar(const Expr *E);

/// Two definitions of one struct (C23 lets a struct be defined again in
/// another scope): the same fields, each written the same way, with every
/// mark ('_Owned', '__counted_by', nullability) and bit-field width. Clang's
/// own compatibility check ignores the marks.
bool sameStructWritten(const RecordDecl *A, const RecordDecl *B);

} // namespace safec
} // namespace clang

#endif
