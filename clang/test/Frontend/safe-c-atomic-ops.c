// <stdatomic.h> read-modify-write operations read and write through their
// pointer as '*p += 1' does: the pointer must be live. An atomic pointer value
// has no rule.
// REQUIRES: system-darwin
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %t/a.c
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %t/freed.c

//--- a.c
// expected-no-diagnostics
#include <stdatomic.h>
_Atomic long hits;
long bump(void) { return atomic_fetch_add(&hits, 1) + atomic_exchange(&hits, 0); }
_Bool swap(_Atomic int *p) {
  int e = 0;
  return atomic_compare_exchange_strong(p, &e, 1);
}
atomic_flag busy = ATOMIC_FLAG_INIT;
void spin(void) {
  while (atomic_flag_test_and_set(&busy))
    ;
  atomic_flag_clear(&busy);
}

//--- freed.c
#include <stdatomic.h>
#include <stdlib.h>
int used_after(void) {
  _Atomic int *__single _Owned _Nullable p = calloc(1, sizeof *p);
  if (!p)
    return 0;
  free(p); // expected-note {{'p' is freed here}}
  return atomic_fetch_add(p, 1); // expected-error {{'p' is written after it was freed}}
}
