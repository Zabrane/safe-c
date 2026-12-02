#include <stdlib.h>
#include <safec.h>
// Not the same owner out argument twice (rule 9).
static int two(int *_Owned _Nullable *p, int *_Owned _Nullable *q){ int *_Nullable b=*q; free(_Take(*p)); return b?*b:0; }
int main(void){ int *_Owned _Nullable __single x=malloc(4); if(!x) return 0; *x=1; int r=two(&x,&x); free(_Take(x)); return r; }
