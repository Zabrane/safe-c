// A failed run-time check under -fsafe-c prints where and why, then traps (a
// Rust-style panic): __safec_panic_at is emitted into the module, flushes
// stdio, prints the message to stderr, and ends in llvm.trap (SIGTRAP, not abort).
// RUN: %clang_cc1 -triple arm64-apple-macosx -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -O0 -debug-info-kind=line-tables-only \
// RUN:   -emit-llvm -o - %s | FileCheck %s
// RUN: %clang_cc1 -triple arm64-apple-macosx -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -O0 -emit-llvm -o - %s \
// RUN:   | FileCheck %s --check-prefix=NODEBUG
// RUN: %clang_cc1 -triple arm64-apple-macosx -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -O0 -emit-llvm \
// RUN:   -mllvm -safec-panic-messages=false -o - %s | FileCheck %s --check-prefix=BARE

// One record per check: where, why, line, column; file and message strings
// are shared. Every failed check of a function branches to one block.
// CHECK-DAG: [[FILE:@[^ ]+]] = {{.*}}c"{{.*}}safe-c-panic.c\00"
// CHECK-DAG: [[WHY:@[^ ]+]] = {{.*}}c"Bounds check failed: indexing above upper bound in 'p[i]'\00"
// CHECK-DAG: @safec.check{{.*}} = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr [[FILE]], ptr [[WHY]], i32 [[@LINE+8]], i32 {{[0-9]+}} }
// NODEBUG-DAG: [[FN:@[^ ]+]] = {{.*}}c"get\00"
// NODEBUG-DAG: @safec.check{{.*}} = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr [[FN]], ptr {{@[^ ]+}}, i32 0, i32 0 }
// CHECK-LABEL: define {{.*}} @get(
// CHECK: safec.panic:
// CHECK-NEXT: %safec.check = phi ptr
// CHECK-NEXT: call void @__safec_panic_at(ptr %safec.check)
// CHECK-NEXT: unreachable
int get(const int *__counted_by(n) p, int n, int i) { return p[i]; }

// CHECK-LABEL: define linkonce_odr hidden void @__safec_panic_at(ptr %0)
// CHECK: call i32 @fflush(ptr null)
// CHECK: call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @{{.*}}, ptr %{{.*}}, i32 %{{.*}}, i32 %{{.*}}, ptr %{{.*}})
// CHECK: call void @llvm.trap()
// CHECK-NEXT: unreachable

// BARE-NOT: __safec_panic
// BARE: call void @llvm.ubsantrap
