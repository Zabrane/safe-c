// RUN: %clang_cc1 -fsyntax-only -fsafe-c -verify %s
// The address of a field of a packed struct may be misaligned for the field's
// type; storing through it is undefined (memory round 9). Plain clang only
// warns. A pointer type whose alignment the field has (char *, void *) is fine.

struct __attribute__((packed)) P { char c; int x; long y; char z; };
void set(int *q);
void bytes(const void *q, unsigned long n);

void f(struct P *s, struct P *h) {
  struct P l = {0};
  set(&l.x);   // expected-error {{the address of 'x' in packed 'P' may not be aligned for its type}}
  long *q = &h->y; // expected-error {{the address of 'y' in packed 'P' may not be aligned for its type}}
  (void)q;
  char *c = &s->z; // ok: char needs no alignment
  (void)c;
  bytes(&s->x, sizeof s->x); // ok: void * needs no alignment
  set(&(&l)->x); // expected-error {{the address of 'x' in packed 'P' may not be aligned for its type}}
}
