// '_Until_next_call' gives any library the contract the compiler's table
// gives getenv: the result is valid until the next call, unless that call
// only reads.
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang -fsafe-c -isystem %t/sys -I %t/types -fsyntax-only -Xclang -verify %t/a.c

//--- sys/dl.h
const char *dl_last_error(void);
int dl_open(const char *name);

//--- types/dl_types.h
#include <dl.h>
#pragma clang safe_c types
const char *_Nullable dl_last_error(void) _Until_next_call;
int dl_open(const char *name __attribute__((noescape)));

//--- a.c
#include "dl_types.h"
#include <stdio.h>
#include <string.h>
int ok(void) {
  const char *_Nullable e = dl_last_error();
  return e && strcmp(e, "none") != 0 && strlen(e) > 2;
}
int stale(void) {
  const char *_Nullable e = dl_last_error(); // expected-note {{'e' is set here}}
  (void)dl_open("libz.dylib");
  return e != NULL; // expected-error {{'e' is compared after a later call, which may reuse the library's buffer}}
}
