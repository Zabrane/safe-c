// Blind thread round 16: a hand-written 'extern' is a global any thread could
// change, the same as its definition; 'safecc -fsyntax-only' never sees the
// link-time check that used to be the only one.
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s

extern int opterr_like; // expected-error {{'opterr_like' can be changed by any thread}}
extern const int fine;
int use(void) { return opterr_like + fine; }
