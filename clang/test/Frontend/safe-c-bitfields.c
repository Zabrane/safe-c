// A bit-field holds a number: it is read and written like one, through a
// pointer that must be live (usability round 2, 2026-11-30).
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s
#include <stdlib.h>
struct reg { unsigned ready : 1; unsigned mode : 3; unsigned count : 12; };
unsigned ok(struct reg *r) {
  r->ready = 1;
  r->mode = 5;
  r->count += 3;
  return r->ready + r->mode + r->count;
}
int stale(void) {
  struct reg *_Owned _Nullable r = malloc(sizeof *r);
  if (!r)
    return 1;
  free(r); // expected-note {{freed here}}
  r->mode = 2; // expected-error {{'r' is used after it was freed}}
  return 0;
}
