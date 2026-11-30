// glibc's headers do not mark gets, strcpy, strcat or sprintf unavailable, so
// Safe C's own list names the replacement, one error per call.
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang_cc1 -fsafe-c -fsyntax-only -isystem %t/sys -verify %t/a.c
//--- sys/string.h
char *strcpy(char *, const char *);
char *strcat(char *, const char *);
//--- sys/stdio.h
char *gets(char *);
int sprintf(char *, const char *, ...);
//--- a.c
#include <stdio.h>
#include <string.h>
void f(const char *s) {
  char b[8];
  gets(b); // expected-error {{'gets' writes a line of any length into the buffer it is given; use 'fgets(buffer, sizeof buffer, stdin)'}}
  strcpy(b, s); // expected-error {{use 'snprintf(buffer, sizeof buffer, "%s", s)'}}
  strcat(b, s); // expected-error {{use 'snprintf' at the end of what the buffer holds}}
  sprintf(b, "%s", s); // expected-error {{use 'snprintf(buffer, sizeof buffer, ...)'}}
}
