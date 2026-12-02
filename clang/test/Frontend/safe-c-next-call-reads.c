// A pointer a library returns until its next call (getenv) lives on across
// calls that only read their arguments: strcmp and the other string builtins,
// and library functions marked 'pure' or 'const'. Any other call ends it.
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s
#include <stdlib.h>
#include <string.h>
int flag(void) {
  const char *_Nullable v = getenv("DEBUG");
  return v && (strcmp(v, "1") == 0 || strcmp(v, "true") == 0 || strlen(v) > 8);
}
int two(void) {
  const char *_Nullable v = getenv("A"); // expected-note {{'v' is set here}}
  const char *_Nullable w = getenv("B");
  return v && w && strcmp(v, w) == 0; // expected-error {{'v' is tested after a later call, which may reuse the library's buffer}}
}
