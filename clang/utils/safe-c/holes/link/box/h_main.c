/* sees handle opaque; connects handle_new (layout A) with the box */
#include <stdlib.h>
#include "op.h"
struct box;
struct box *_Owned _Nullable box_new(void);
void box_put(struct box *b, struct handle *_Owned h);
void use_box(struct box *b);
int main(void) {
  struct box *_Owned _Nullable b = box_new();
  if (!b) return 1;
  struct handle *_Owned _Nullable h = handle_new(3);
  if (!h) { free(b); return 1; }
  box_put(b, h);
  use_box(b);
  free(b);
  return 0;
}
