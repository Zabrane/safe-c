#include <stdlib.h>
#include <safec.h>
// '_Noescape' does not change where a result comes from (rule 2).
static int *_Nullable inside(int *_Owned _Nullable *p _Noescape){ return *p; }
int main(void){ int *_Owned _Nullable __single x=malloc(4); int *_Nullable r=inside(&x); free(_Take(x)); return r?*r:0; }
