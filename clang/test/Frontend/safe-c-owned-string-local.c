// strdup's result kept in an '_Owned' local that is not a string: the message
// says to declare it one (usability round 2, 2026-11-30).
// RUN: %clang -fsafe-c -fsafe-c-bounds=runtime -fsyntax-only -Xclang -verify %s
#include <stdlib.h>
#include <string.h>
int bad(void) {
  char *_Owned _Nullable copy = strdup("hi"); // expected-error {{'copy' is '_Owned', but as a local 'char *' it is a buffer with bounds}}
  free(copy);
  return 0;
}
int good(void) {
  char *_Owned _Nullable __null_terminated copy = strdup("hi");
  free(copy);
  return 0;
}


// An owner picked with ?: is borrowed, not moved; the message says so.
struct node { struct node *_Owned _Nullable next; };
struct node *_Owned _Nullable pick(struct node *_Owned _Nullable a, struct node *_Owned _Nullable b) {
  struct node *_Owned _Nullable r = a ? a : b; // expected-error {{an owner picked with '?:' is borrowed, not moved; pick it in an 'if' and an 'else'}}
  return r;
}
