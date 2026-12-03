// A struct copy or a memcpy traps if its two ranges overlap ('u.a = u.b.a',
// memory rounds 10 and 11). The check compares the two addresses as
// integers, which keeps a local out of registers, so after inlining
// SafeCOverlapFoldPass drops it when one side is a local whose address never
// escapes and the other side is not computed from it: nothing else can point
// into such a local.
// RUN: %clang_cc1 -mllvm -safec-panic-messages=false -triple arm64-apple-macosx -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -O1 -emit-llvm -o - %s | FileCheck %s
// At -O0 nothing is folded.
// RUN: %clang_cc1 -mllvm -safec-panic-messages=false -triple arm64-apple-macosx -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -O0 -emit-llvm -o - %s | FileCheck %s --check-prefix=O0

struct A { int v[64]; };
struct P { long a, b, c, d; };
struct B { int pad; struct A a; };
union U { struct A a; struct B b; };
struct D { unsigned n; const unsigned char *__bidi_indexable ptr; };
struct Two { struct P p[2]; };

// O0: !safec.overlap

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

// XXH_read64's shape: a helper that wraps memcpy, inlined, copying into a
// local from a parameter. The local reaches a register.
// CHECK-LABEL: define {{.*}} @read64(
// CHECK-NOT: alloca
// CHECK-NOT: ptrtoint
// CHECK: ret
static void *copy_bytes(void *__sized_by(n) d, const void *__sized_by(n) s, unsigned long n) {
  return __builtin_memcpy(d, s, n);
}
unsigned long long read64(const void *__sized_by(8) p) {
  unsigned long long v;
  copy_bytes(&v, p, sizeof(v));
  return v;
}

// A wide pointer passed by value: the copy into the argument temporary is
// dropped once the callee is inlined.
// CHECK-LABEL: define {{.*}} @by_value(
// CHECK-NOT: alloca
// CHECK-NOT: ptrtoint
// CHECK: ret
static unsigned first(struct D d) { return d.n ? d.ptr[0] : 0; }
unsigned by_value(struct D *d) { return first(*d); }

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
// CHECK: ubsantrap
// CHECK: ret
int union_overlap(void) {
  union U u = {0};
  u.a = u.b.a;
  return u.a.v[0];
}

// Both sides computed from one local: still checked.
// CHECK-LABEL: define {{.*}} @same_local(
// CHECK: ptrtoint
// CHECK: ret
long same_local(struct Two *t, int i, int j) {
  struct Two l = *t;
  l.p[i & 1] = l.p[j & 1];
  return l.p[0].a;
}

// The source is the local or the parameter: still checked.
// CHECK-LABEL: define {{.*}} @either(
// CHECK: ptrtoint
// CHECK: ret
long either(const struct P *s, int c) {
  struct P l = {0};
  const struct P *q = c ? &l : s;
  l = *q;
  return l.a;
}

// A parameter on both sides: still checked.
// CHECK-LABEL: define {{.*}} @two_params(
// CHECK: ptrtoint
// CHECK: ret
void two_params(struct A *d, const struct A *s) { *d = *s; }
