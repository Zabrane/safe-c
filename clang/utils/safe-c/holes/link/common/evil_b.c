#include <stdlib.h>
struct handle { long a; long *_Owned _Nullable b; };   /* wrong layout on purpose */
void evil(struct handle *h) {
  h->a = 0x4141414141414141;      /* overwrites 'secret' with a wild pointer */
  free(_Take(h->b));
}
