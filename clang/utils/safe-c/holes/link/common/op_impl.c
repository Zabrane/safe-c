#include <stdlib.h>
#include "op.h"
struct handle { int *_Owned _Nullable secret; int v; };
struct handle *_Owned _Nullable handle_new(int v) {
  struct handle *_Owned _Nullable h = calloc(1, sizeof *h);
  if (!h) return NULL;
  h->secret = calloc(1, sizeof(int));
  h->v = v;
  return h;
}
int handle_get(const struct handle *h) { return h->secret ? *h->secret + h->v : h->v; }
void handle_free(struct handle *_Owned h) { free(_Take(h->secret)); free(h); }
