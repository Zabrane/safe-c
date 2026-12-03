// RUN: %clang_cc1 -fsyntax-only -fbounds-safety -verify %s
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s

// Declaring a large array must not walk its elements (issue 10: this took
// about a minute before the value-terminated init check skipped element
// types that cannot hold a __terminated_by type).

// expected-no-diagnostics

static _Thread_local char g[0x7fffffff];

int main(void) {
  double a[0x7fffffff];
  struct { int x; char s[16]; } b[0x7fffff];
  (void)a; (void)b; (void)g;
  return 0;
}
