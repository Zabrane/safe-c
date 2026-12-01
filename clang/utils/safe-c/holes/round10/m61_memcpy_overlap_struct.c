#include <stdio.h>
#include <string.h>
struct R { int a[6]; };
int main(void) { struct R r = {{1, 2, 3, 4, 5, 6}}; int *d = &r.a[0]; memcpy(d, &r.a[1], 4 * sizeof(int)); printf("%d\n", r.a[0]); return 0; }
