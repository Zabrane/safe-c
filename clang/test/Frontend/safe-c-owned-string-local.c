// strdup's result kept in an '_Owned' local that is not a string: the message
// says to declare it one (usability round 2, 2026-11-30).
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s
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

