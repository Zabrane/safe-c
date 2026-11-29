#include <stdlib.h>
#include <safec.h>
// An owner out argument is the address of an owner, not of a borrow (rule 15).
static void drop(int *_Owned _Nullable *p){ free(_Take(*p)); }
int main(void){ int *_Owned _Nullable __single x=malloc(4); int *_Nullable __single b=x; drop(&b); free(_Take(x)); return 0; }
