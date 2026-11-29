// A program gives an unannotated library function a contract by declaring it
// again with the annotations its header lacks; the library's header stays as
// it is. Not for a function the compiler's own table has a contract for.
// REQUIRES: system-darwin
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang -fsafe-c -isystem %t/sys -fsyntax-only -Xclang -verify %t/a.c
// RUN: %clang -fsafe-c -isystem %t/sys -fsyntax-only -Xclang -verify %t/table.c

//--- sys/pkt.h
struct pkt { int size; };
struct pkt *pkt_alloc(void);
void pkt_unref(struct pkt *p);
int pkt_len(const struct pkt *p);
char *strdup(const char *s);

//--- a.c
#include <pkt.h>
#include <stdlib.h>
struct pkt *_Owned _Nullable pkt_alloc(void);
void pkt_unref(struct pkt *_Owned p);
// Redeclared as it is: it frees nothing and keeps nothing.
int pkt_len(const struct pkt *p);
int ok(void) {
  struct pkt *_Owned _Nullable __single p = pkt_alloc();
  if (!p) return 0;
  int n = pkt_len(p);
  pkt_unref(p);
  return n;
}
int used_after(void) {
  struct pkt *_Owned _Nullable __single p = pkt_alloc();
  if (!p) return 0;
  pkt_unref(p); // expected-note {{'p' is passed to 'pkt_unref' here}}
  return pkt_len(p); // expected-error {{'p' is passed to 'pkt_len' after it was passed to 'pkt_unref'}}
}
int leaks(void) {
  struct pkt *_Owned _Nullable __single p = pkt_alloc();
  return p ? 1 : 0; // expected-error {{still owns memory}}
}

//--- table.c
#include <pkt.h>
char *_Static strdup(const char *s); // expected-error {{an earlier declaration marks the result differently}}
