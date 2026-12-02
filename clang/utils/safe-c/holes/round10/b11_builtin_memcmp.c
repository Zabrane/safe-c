#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
int main(int argc, char **argv) {
char a[4] = {1,2,3,4}; char b[64] = {1,2,3,4}; printf("%d\n", __builtin_memcmp(a, b, 64));
return 0; }
