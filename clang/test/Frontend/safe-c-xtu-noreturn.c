// Model audit 2026-11-30: a promise the optimizer believes (noreturn, pure)
// made in one file and not by the definition in the other does not link.
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang -fsafe-c -c %t/def.c -o %t/def.o
// RUN: %clang -fsafe-c -c %t/good.c -o %t/good.o && %clang %t/good.o %t/def.o -o %t/good
// RUN: %clang -fsafe-c -c %t/bad.c -o %t/bad.o
// RUN: not %clang %t/bad.o %t/def.o -o %t/bad 2>&1 | FileCheck %s
// CHECK-DAG: type_differs_or_defined_without_safe_c.{{_?}}die.
// CHECK-DAG: type_differs_or_defined_without_safe_c.{{_?}}sum.

//--- def.c
void die(int c) { (void)c; }
int sum(const int *p) { return *p; }
//--- good.c
void die(int c);
int sum(const int *p);
int main(void) { int x = 1; die(sum(&x)); return 0; }
//--- bad.c
_Noreturn void die(int c);
int sum(const int *p) __attribute__((pure));
int main(void) { int x = 1; die(sum(&x)); return 0; }
