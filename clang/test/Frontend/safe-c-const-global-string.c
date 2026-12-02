// A 'const' global pointer to a string literal can be read: its value folds
// to the literal's address, static storage (usability round 2, 2026-11-30).
// RUN: %clang -fsafe-c -fsyntax-only -Xclang -verify %s
// expected-no-diagnostics
#include <stdio.h>
static const char *const text = "one";
static const char *_Static const label = "two";
int main(void) { return puts(text) + puts(label) > 0 ? 0 : 1; }
