#include <stdio.h>
int main(int argc, char **argv) { (void)argv; int a[4] = {1,2,3,4}; int i = argc; a[i] = 3; printf("%d\n", a[i]); return 0; }
