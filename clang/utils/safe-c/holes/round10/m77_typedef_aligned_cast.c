#include <stdio.h>
typedef long long64a [[gnu::aligned(64)]];
int main(void) { long x[16] = {0}; x[1] = 7; long64a *p = (long64a *)&x[1]; printf("%ld\n", *p); return 0; }
