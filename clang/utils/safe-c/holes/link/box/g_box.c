/* sees handle opaque; a box that holds one. Its three symbols reach handle
   only through each other, so no search from any of them finds a definition. */
#include <stdlib.h>
struct handle;
struct box { struct handle *_Owned _Nullable h; };
struct box *_Owned _Nullable box_new(void) { return calloc(1, sizeof(struct box)); }
void box_put(struct box *b, struct handle *_Owned h) { free(_Take(b->h)); b->h = h; }
struct handle *_Owned _Nullable box_take(struct box *b) { return _Take(b->h); }
