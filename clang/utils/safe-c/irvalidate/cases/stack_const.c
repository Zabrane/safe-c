#include <stdio.h>
struct S { int a; int b[3]; };
int main(void) { int a[4] = {1,2,3,4}; struct S s; s.a = 1; s.b[2] = 5; a[3] = 7; printf("%d %d %d\n", a[3], s.b[2], s.a); return 0; }
