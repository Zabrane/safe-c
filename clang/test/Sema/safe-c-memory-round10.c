// Memory round 10: misalignment the checker missed, and two builtins that
// carry no bounds.
// RUN: %clang_cc1 -fsyntax-only -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -triple arm64-apple-macosx14 -include safec.h -verify %s

struct __attribute__((packed)) S { char c; int a[2]; };
struct __attribute__((aligned(256))) Big { int x; };
typedef int int16a __attribute__((aligned(16))); // expected-error {{an 'aligned' type alias changes what a pointer to it promises}}
void use(const int *p __counted_by(2));
void *_Nullable __sized_by(n) get(unsigned long n);

void f(struct S *s, char *b, char *d) {
  use(s->a); // expected-error {{the address of 'a' in packed 'S' may not be aligned for its type}}
  struct Big *_Nullable g = get(sizeof(struct Big)); // expected-error {{'struct Big' needs more alignment than 'malloc' gives}} expected-error {{converting 'void}} expected-note {{keep the typed pointer}}
  (void)g;
  __builtin_bzero(b, 4); // expected-error {{'__builtin_bzero' is a compiler builtin that accesses memory without any check}}
  (void)__builtin_memcmp(b, d, 4); // expected-error {{'__builtin_memcmp' is a compiler builtin that accesses memory without any check}}
}
