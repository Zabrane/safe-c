// A file that sees a struct only declared cannot compare its contents at link
// time, so each definer labels the struct for each symbol (__safec_tagof),
// and a file that connects two symbols reaching it merges their labels at
// startup, panicking if they differ (review S1: an opaque handle passed to a
// function built with another layout). The run-time half is in
// clang/utils/safe-c/holes/link.
// RUN: split-file %s %t
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/impl.c -o - | FileCheck %s --check-prefix=IMPL
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/user.c -o - | FileCheck %s --check-prefix=USER
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/fwd.c -o - | FileCheck %s --check-prefix=FWD
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/one.c -o - | FileCheck %s --check-prefix=ONE
// The label is the contents' hash: equal for the same layout, not for another.
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/impl.c -o - | grep -o '__safec_tag\.handle\.[0-9A-F]*' | sort -u > %t/a
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/same.c -o - | grep -o '__safec_tag\.handle\.[0-9A-F]*' | sort -u > %t/same
// RUN: %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -emit-llvm %t/other.c -o - | grep -o '__safec_tag\.handle\.[0-9A-F]*' | sort -u > %t/other
// A constructor could run before the check, so it must be '__unsafe'.
// RUN: not %clang_cc1 -fsafe-c -include safec.h -triple arm64-apple-macosx13 -fsyntax-only %t/ctor.c 2>&1 | FileCheck %s --check-prefix=CTOR
// RUN: diff %t/a %t/same
// RUN: not diff %t/a %t/other

// IMPL-DAG: @__safec_tag.handle.[[H:[0-9A-F]+]] = weak_odr constant { ptr, i8 } { ptr null, i8 1 }
// IMPL-DAG: @__safec_tagof.handle_new.handle = weak_odr constant ptr @__safec_tag.handle.[[H]]
// A struct reached only through a field gets a label too.
// IMPL-DAG: @__safec_tagof.handle_new.inner = weak_odr constant ptr @__safec_tag.inner.
// IMPL-NOT: __safec_opaque_struct_check

// USER-DAG: @__safec_tagof.handle_new.handle = external constant ptr
// USER-DAG: @__safec_tagof.evil.handle = external constant ptr
// USER-DAG: @llvm.global_ctors = appending global {{.*}} { i32 0, ptr @__safec_opaque_struct_check
// USER-LABEL: define internal void @__safec_opaque_struct_check()
// USER: load ptr, ptr @__safec_tagof.handle_new.handle
// USER: load ptr, ptr @__safec_tagof.evil.handle
// USER: call void @__safec_struct_union(
// USER-LABEL: define linkonce_odr hidden void @__safec_struct_union(
// USER: call void @__safec_panic_at(

// FWD-DAG: @__safec_node.handle = internal global { ptr, i8 } zeroinitializer
// FWD-DAG: @__safec_tagof.fwd.handle = weak_odr constant ptr @__safec_node.handle
// FWD-DAG: @__safec_tagof.evil.handle = external constant ptr
// FWD-LABEL: define internal void @__safec_opaque_struct_check()
// FWD: load ptr, ptr @__safec_tagof.fwd.handle
// FWD: load ptr, ptr @__safec_tagof.evil.handle

// CTOR: ctor.c:3:16: error: a 'constructor' function runs before or after 'main'
// CTOR: ctor.c:4:16: error: a 'destructor' function runs before or after 'main'
// CTOR-NOT: error:

// One symbol connects nothing.
// ONE: @__safec_tagof.count.handle = external constant ptr
// ONE-NOT: __safec_opaque_struct_check

//--- impl.c
struct inner { int x; };
struct handle { struct inner *_Owned _Nullable in; int v; };
struct handle *_Owned _Nullable handle_new(int v) { return 0; }

//--- same.c
struct inner { int x; };
struct handle { struct inner *_Owned _Nullable in; int v; };
void evil(struct handle *h) {}

//--- other.c
struct handle { long a; long b; };
void evil(struct handle *h) {}

//--- user.c
struct handle;
struct handle *_Owned _Nullable handle_new(int v);
void handle_free(struct handle *_Owned h);
void evil(struct handle *h);
void run(void) {
  struct handle *_Owned _Nullable h = handle_new(3);
  if (h) {
    evil(h);
    handle_free(h);
  }
}

//--- fwd.c
struct handle;
void evil(struct handle *h);
void fwd(struct handle *h) { evil(h); }

//--- one.c
struct handle;
int count(const struct handle *_Nullable h);
int run(void) { return count(0); }

//--- ctor.c
void hello(void);
__unsafe __attribute__((constructor)) static void ok(void) { hello(); }
__attribute__((constructor)) static void early(void) { hello(); }
__attribute__((destructor)) static void late(void) { hello(); }
