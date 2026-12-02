// A local array of string literals is rejected; the message names the
// spelling that is accepted (usability round 2026-11-30).
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s
#include <stdio.h>
int bad(void) {
  const char *names[] = {"red", "green"}; // expected-error {{a table that never changes (string literals, functions) is 'static const char *const names[] = {...}'}} expected-error {{this initializer puts a pointer in a field}}
  return puts(names[0]);
}
int good(void) {
  static const char *const names[] = {"red", "green"};
  return puts(names[1]);
}
