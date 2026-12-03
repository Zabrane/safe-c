// A global initializer ClangIR cannot build is an error, not a crash (it went
// on with no initializer).
// RUN: %clang_cc1 -fsyntax-only -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety -fnullability-default=nonnull -triple arm64-apple-macosx13 \
// RUN:   -mllvm -safe-c-ownership=true -mllvm -safe-c-redeclared=false -include safec.h -verify %s
static const int g4[4] = {1, 2, 3, 4};
struct B { int n; const int *_Static __counted_by(n) p; };
static const struct B gb = {4, g4}; // expected-error {{Safe C cannot check this yet}}
int main(void) { return gb.p[0]; }
