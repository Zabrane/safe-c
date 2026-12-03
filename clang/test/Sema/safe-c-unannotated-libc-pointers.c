// glibc and musl have no bounds annotations, so the pointers their globals,
// fields and return values give a program were __unsafe_indexable, which the
// program cannot pass anywhere: put(stdout) was an error on Linux and in the
// wasm playground. Under Safe C they are __single, as annotated headers say:
// one object, and indexing past it is still rejected.
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang_cc1 -isystem %t/sys -fsyntax-only -fsafe-c -fsafe-c-bounds=runtime -fbounds-safety -fnullability-safety -fnullability-default=nonnull -triple x86_64-unknown-linux-gnu \
// RUN: -mllvm -safe-c-redeclared=false -verify %t/a.c

//--- sys/stdio.h
typedef struct _IO_FILE FILE;
extern FILE *const stdout;
extern FILE *stderr;
FILE *fopen(const char *path, const char *mode);
struct pair { int *first; };
struct pair *get_pair(void);
const int *one_int(void); // expected-note {{'one_int' declared here}}

//--- a.c
#include <stdio.h>
int put(FILE *f) { return f != 0; }
int a(void) { return put(stdout) + put(stderr); }
int b(void) { FILE *_Nullable __attribute__((__single__)) f = fopen("x", "r"); return f ? put(f) : 0; }
int c(void) { struct pair *p = get_pair(); return *p->first; }
int d(void) { const int *_Nullable p = one_int(); return p ? p[0] : 0; }
int e(void) {
  const int *_Nullable p = one_int(); // expected-note {{pointer 'p' initialized here}}
  return p ? p[1] : 0; // expected-error {{indexing into a __bidi_indexable local variable 'p' initialized from __single return value from call to 'one_int' results in a trap}}
}
