/* the layout op_impl.c defines, so this program must run */
#include <stdlib.h>
struct handle { int *_Owned _Nullable secret; int v; };
void evil(struct handle *h) { h->v = 4; }
