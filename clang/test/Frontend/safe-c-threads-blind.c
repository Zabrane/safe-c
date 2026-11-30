// Rules added for the blind attack on threads (2026-11-29,
// clang/utils/safe-c/races/blind): each case is one way a program got a race
// past the compiler.
// REQUIRES: system-darwin
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang -fsafe-c -iquote %S/../../../safe-c-std -fsyntax-only -Xclang -verify %t/sema.c
// RUN: %clang -fsafe-c -iquote %S/../../../safe-c-std -fsyntax-only -Xclang -verify %t/main.c
// RUN: %clang -fsafe-c -iquote %S/../../../safe-c-std -fsyntax-only -Xclang -verify %t/kept.c
// RUN: %clang -fsafe-c -iquote %S/../../../safe-c-std -fsyntax-only -Xclang -verify %t/lockaddr.c
// RUN: %clang -fsafe-c -iquote %S/../../../safe-c-std -fsyntax-only -Xclang -verify %t/lockstore.c

//--- common.h
#define THREAD_NAME workers
#define THREAD_JOB struct job
struct job { int n; };
#include "thread.h"

//--- sema.c
#include "common.h"
#include <stdatomic.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
struct mutex lock = MUTEX_INIT;
long hits _Guarded_by(lock);
static long *id(long *p) { return p; }
// A borrow a call returns comes from its first borrowed argument (g07).
long *kept(void) {
  mutex_lock(&lock);
  long *p = id(&hits); // expected-error {{hits is guarded by a lock, and this call returns a pointer that may be into it}}
  mutex_unlock(&lock);
  return p;
}
struct mutex bare; // expected-error {{'bare' is a lock, and a lock that is not initialized may lock nothing}}
_Atomic long count;
void init(void) { atomic_init(&count, 0); } // expected-error {{'atomic_init' is not an atomic operation}}
void clear(void) { memset(&count, 0, sizeof count); } // expected-error {{a pointer to an '_Atomic' object used as a plain pointer}}
int opt(void) { return optind; } // expected-error {{'optind' is a variable of the C library that any thread may change}}
char *when(const time_t *t) { return ctime(t); } // expected-error {{'ctime' writes into one buffer the whole program shares}}
int peek(struct workers *w) { return w->result; } // expected-error {{'result' is a field of 'workers', which is '_Private'}}

//--- main.c
#include "common.h"
struct mutex lock = MUTEX_INIT;
long hits _Guarded_by(lock);
// No one calls main, so no one holds the lock for it (g02).
int main(void) _Requires(&lock) { // expected-error {{'main' is called by no one, so no lock is held when it starts}}
  hits++;
  return 0;
}

//--- kept.c
#include "common.h"
struct mutex lock = MUTEX_INIT;
long hits _Guarded_by(lock);
// The caller may have passed '&hits' (g03).
void bump(long *p) _Requires(&lock) {
  mutex_unlock(&lock); // expected-error {{'bump' requires 'lock', so it keeps it for the whole call}}
  (*p)++;
  mutex_lock(&lock);
}

//--- lockaddr.c
#include "common.h"
#include <string.h>
struct mutex lock = MUTEX_INIT;
// Rewriting a lock while another thread holds it (g51).
void wipe(void) { memset(&lock, 0, sizeof lock); } // expected-error {{'lock' is a lock: its address goes only to a function that takes or gives back a lock}}

//--- lockstore.c
#include "common.h"
struct mutex lock = MUTEX_INIT;
struct mutex fresh = MUTEX_INIT;
void reset(void) { lock = fresh; } // expected-error {{is a lock: its address goes only to a function that takes or gives back a lock}}
