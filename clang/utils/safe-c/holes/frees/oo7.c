#include <stdlib.h>
#include <safec.h>
// x may be null after the call, though it was tested before it.
static void drop(int *_Owned _Nullable *p){ free(_Take(*p)); }
int main(void){ int *_Owned _Nullable __single x=malloc(4); if(!x) return 0; *x=1; drop(&x); int r=*x; free(_Take(x)); return r; }
