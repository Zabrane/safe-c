#include <stdio.h>
struct P { int x, y; };
static int get(int n, struct P *__counted_by(n) p, int k) { return (p + k)->y; }
int main(void) { struct P a[2] = {{1,2},{3,4}}; printf("%d\n", get(2, a, 1)); return 0; }
