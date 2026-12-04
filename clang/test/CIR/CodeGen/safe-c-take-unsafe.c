// A misused _Take is an error even in '__unsafe' code: it is not valid code,
// and the ownership pass must not see it (issue 31 crashed CIRGen here).
// RUN: %clang_cc1 -fsyntax-only -fsafe-c -fbounds-safety -fnullability-safety -fnullability-default=nonnull -triple arm64-apple-macosx13 \
// RUN: -mllvm -safe-c-ownership=true -mllvm -safe-c-redeclared=false -include safec.h -verify %s

struct bridge;
void free_b(struct bridge *_Owned b);

__unsafe void take_int(void) {
  int b = 0;
  free_b(_Take(b)); // expected-error {{'_Take' moves a pointer out of a field or global}}
}

struct node { struct node *_Owned next; };
__unsafe void take_nonnull(struct node *n) {
  free_b((struct bridge *_Owned)_Take(n->next)); // expected-error {{'_Take' leaves null behind, so 'next' must be declared '_Nullable'}}
}
