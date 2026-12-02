#include <stdio.h>
typedef int int16a [[gnu::aligned(16)]];
static int rd(int16a *p) { return *p; }
int main(void) { int x[8] = {1, 2, 3, 4, 5, 6, 7, 8}; int *q = &x[1]; printf("%d\n", rd(q)); return 0; }
