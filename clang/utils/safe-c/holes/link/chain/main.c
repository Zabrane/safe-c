/* sees handle opaque; passes a layout-A handle to fwd */
#include <stdio.h>
#include "op.h"
void fwd(struct handle *h);
int main(void) {
  struct handle *_Owned _Nullable h = handle_new(3);
  if (!h) return 1;
  fwd(h);
  printf("%d\n", handle_get(h));
  handle_free(h);
  return 0;
}
