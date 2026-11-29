#include <stdlib.h>
#include <safec.h>
// The call ends every borrow of what x owns (OUTARGS.md rule 14).
static void drop(int *_Owned _Nullable *p){ free(_Take(*p)); }
int main(void){ int *_Owned _Nullable __single x=malloc(4); int *_Nullable b=x; drop(&x); free(_Take(x)); return b?*b:0; }
