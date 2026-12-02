// Memory round 11: '#pragma pack' packs a struct with no packed attribute,
// and the packed-field check missed '&s.x' in it.
// RUN: %clang_cc1 -fsyntax-only -fsafe-c -include safec.h -verify %s

#pragma pack(1)
struct S { char c; int x; int a[2]; };
#pragma pack()
void set(int *q);

void f(struct S *s) {
  set(&s->x); // expected-error {{the address of 'x' in packed 'S' may not be aligned for its type}}
  set(s->a);  // expected-error {{the address of 'a' in packed 'S' may not be aligned for its type}}
  int v = s->x; // ok: a plain read is done unaligned
  (void)v;
}
