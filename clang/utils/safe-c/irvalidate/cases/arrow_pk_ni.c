#include <stdio.h>
struct P { int x, y; };
__attribute__((noinline)) int get(int n, struct P *__counted_by(n) p, int k) { return (p + k)->y; }
int main(int argc, char **argv) { (void)argv; struct P a[2] = {{1,2},{3,4}}; printf("%d\n", get(2, a, argc)); return 0; }
