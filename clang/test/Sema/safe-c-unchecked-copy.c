// Memory round 13: a struct holding state a library manages (z_stream,
// yaml_parser_t, png_image) was copied, and both copies freed it.
// RUN: %clang_cc1 -fsyntax-only -fsafe-c -include safec.h -verify %s

struct internal;
struct stream { int *_Unchecked _Nullable state; int avail; };
struct __attribute__((annotate("safec_nocopy"))) parser;
struct parser { int *buf; int n; };
void use(struct stream *s);
void usep(struct parser *p);

void f(struct stream *a, struct parser *p) {
  struct stream t = *a; // expected-error {{'struct stream' holds state its library or an '__unsafe' function manages}}
  use(&t);
  struct parser q = *p; // expected-error {{'struct parser' holds state its library or an '__unsafe' function manages}}
  usep(&q);
  *a = t; // expected-error 2 {{'struct stream' holds state}}
  int n = a->avail; // ok: a field, not the struct
  (void)n;
}
