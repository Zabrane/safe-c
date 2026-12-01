// A struct copy traps if its two ranges overlap ('u.a = u.b.a', memory round
// 11). The check compares the two addresses as integers, which keeps a local
// out of registers, so it is dropped when one side is a local whose address
// never escapes and the other side is not computed from it: nothing else can
// point into such a local.
// RUN: %clang_cc1 -mllvm -safec-panic-messages=false -triple arm64-apple-macosx -fsafe-c -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -O0 -emit-llvm -o - %s | FileCheck %s

struct A { int v[64]; };
struct P { long a, b, c, d; };
struct B { int pad; struct A a; };
union U { struct A a; struct B b; };
struct D { unsigned n; const unsigned char *__bidi_indexable ptr; };

// A temporary the copy goes into, which nothing else can reach: no check.
// CHECK-LABEL: define {{.*}} @read_field(
// CHECK-NOT: ptrtoint
// CHECK: ret
unsigned read_field(struct D *d) { const unsigned char *__bidi_indexable p = d->ptr; return d->n + (p != 0); }

// The caller's return slot is not a local here: still checked.
// CHECK-LABEL: define {{.*}} @return_field(
// CHECK: ptrtoint
// CHECK: ret
const unsigned char *__bidi_indexable return_field(struct D *d) { return d->ptr; }

// A local that never escapes, copied from a parameter: no check.
// CHECK-LABEL: define {{.*}} @from_param(
// CHECK-NOT: ptrtoint
// CHECK: ret
int from_param(const struct P *s) {
  struct P l;
  l = *s;
  return (int)l.a;
}

// The local's address is passed on, so the parameter may point into it.
// CHECK-LABEL: define {{.*}} @escaped(
// CHECK: ptrtoint
// CHECK: ret
void keep(struct A *p);
int escaped(const struct A *s) {
  struct A l;
  keep(&l);
  l = *s;
  return l.v[0];
}

// Both sides inside one union local: still checked, and this one fails.
// CHECK-LABEL: define {{.*}} @union_overlap(
// CHECK: ptrtoint
// CHECK: ret
int union_overlap(void) {
  union U u = {0};
  u.a = u.b.a;
  return u.a.v[0];
}

// A parameter on both sides: still checked.
// CHECK-LABEL: define {{.*}} @two_params(
// CHECK: ptrtoint
// CHECK: ret
void two_params(struct A *d, const struct A *s) { *d = *s; }
