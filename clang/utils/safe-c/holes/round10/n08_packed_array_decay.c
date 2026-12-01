#include <stdio.h>
struct [[gnu::packed]] S { char c; int a[2]; };
int main(void) { struct S s = {1, {2, 3}}; int *p = s.a; printf("%d\n", *p); return 0; }
