#include <stdio.h>
#include <string.h>
int main(void) { char b[16] = "abcdefghijklmno"; memcpy(b, b + 2, 8); printf("%s\n", b); return 0; }
