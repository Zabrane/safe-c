// A subscript with a constant, non-negative offset gets 'nuw' so that
// ConstraintElimination can drop checks implied by earlier ones; a variable or
// negative offset does not (it could wrap, and the GEP comes before its checks).
// RUN: %clang_cc1 -mllvm -safec-panic-messages=false -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -w -O0 -triple arm64-apple-macosx -emit-llvm %s -o - | FileCheck %s
// RUN: %clang_cc1 -mllvm -safec-panic-messages=false -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -w -O2 -triple arm64-apple-macosx -emit-llvm %s -o - | FileCheck %s --check-prefix=OPT

#include <ptrcheck.h>

// CHECK-LABEL: define {{.*}} @put8(
// CHECK: getelementptr nuw i8, ptr %{{.*}}, i64 7
// OPT-LABEL: define {{.*}} @put8(
// OPT-COUNT-2: br i1
// OPT-NOT: br i1
// OPT: ret void
void put8(unsigned char *__indexable o, int a) {
  o[0] = a; o[7] = a; o[1] = a; o[6] = a; o[2] = a; o[5] = a; o[3] = a; o[4] = a;
}

// CHECK-LABEL: define {{.*}} @var(
// CHECK-NOT: getelementptr nuw i8
// CHECK: ret
void var(unsigned char *__bidi_indexable o, long i) { o[i] = 0; o[-1] = 0; }
