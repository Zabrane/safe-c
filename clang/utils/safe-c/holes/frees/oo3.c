#include <stdlib.h>
#include <safec.h>
// No other argument reaches what the owner out argument owns (rule 9).
static int f(int *_Owned _Nullable *p, const int *_Nullable q){ free(_Take(*p)); return q?*q:0; }
int main(void){ int *_Owned _Nullable __single x=malloc(4); if(!x) return 0; *x=1; int r=f(&x,x); free(_Take(x)); return r; }
