#include <stdio.h>
int main(void) { char a[4] = {1, 2, 3, 4}; __builtin_bzero(a, 32); printf("%d\n", a[0]); return 0; }
