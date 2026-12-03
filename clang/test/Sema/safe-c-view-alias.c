// Memory round 12: a struct beside a terminated buffer may hold a writable
// pointer into it ('_View' by value or behind a const pointer).
// RUN: %clang_cc1 -fsyntax-only -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety \
// RUN:   -fnullability-default=nonnull -include safec.h -verify %s

struct _View wv { char *__counted_by(n) p; unsigned long n; };
unsigned long len(const char *__null_terminated s _Noescape, struct wv w);
unsigned long lenp(const char *__null_terminated s _Noescape, const struct wv *w);
unsigned long g(void) {
  char buf[8] = "abcdefg";
  struct wv w = {buf, 8};
  return len(buf, w) + // expected-error {{this argument could change it after that}}
         lenp(buf, &w); // expected-error {{this argument could change it after that}}
}

// Any other struct can hold no borrow of another buffer: only where the
// string itself came from.
struct rec { char *__counted_by(n) text; unsigned long n; };
unsigned long put(struct rec *r, const char *__null_terminated s _Noescape);
unsigned long h(struct rec *r) {
  char local[4] = "abc";
  return put(r, local) + // ok: a 'struct rec' cannot point at 'local'
         put(r, (const char *__null_terminated)"x");
}
