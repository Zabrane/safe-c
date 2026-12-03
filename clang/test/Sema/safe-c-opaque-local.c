// A local pointer to a struct the file only declares is __single: it can be
// set from a library's __single result, and indexing it is an error.
// RUN: %clang_cc1 -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fsyntax-only -verify %s
struct handle; // expected-note {{forward declaration}}
struct handle *__attribute__((__single__)) find(int id);
struct full { int x; };
struct full *__attribute__((__single__)) one(void);
void f(void) {
  struct handle *h = find(1);
  (void)h;
  struct full *p = one(); // a complete struct keeps the bounds a local carries
  (void)p[0];
  void *v = 0;
  (void)v;
}
void g(struct handle *h0) {
  struct handle *h = h0;
  h++; // expected-error {{arithmetic on a pointer to an incomplete type 'struct handle'}}
}
