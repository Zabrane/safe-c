#ifndef ONCE
#define ONCE
#include <stdio.h>
#include <net/if.h>
#include "t02_types_selfinclude.c"
int main(void) { char b[1]; char *_Nullable r = if_indextoname(1, b); if (r) printf("%d\n", b[0]); return 0; }
#else
#pragma clang safe_c types
char *_Nullable if_indextoname(unsigned int, char *__counted_by(1));
#endif
