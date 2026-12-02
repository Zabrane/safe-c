#include <stdio.h>
static int get(int n, const int *__counted_by(n) a, int i) { return a[i]; }
static void put(int n, int *__counted_by(n) a, int i, int v) { a[i] = v; }
int main(void) { int a[4] = {1,2,3,4}; put(4, a, 2, 9); printf("%d\n", get(4, a, 2)); return 0; }
