#include <stdlib.h>
#include <safec.h>
// A result may come from what *p holds, so it borrows from x (rule 3).
static int *_Nullable inside(int *_Owned _Nullable *p){ return *p; }
int main(void){ int *_Owned _Nullable __single x=malloc(4); int *_Nullable r=inside(&x); free(_Take(x)); return r?*r:0; }
