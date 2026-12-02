/* sees handle and box opaque; connects box_take with evil (layout B) */
#include <stdlib.h>
struct handle;
struct box;
struct handle *_Owned _Nullable box_take(struct box *b);
void evil(struct handle *h);
void use_box(struct box *b) {
  struct handle *_Owned _Nullable h = box_take(b);
  if (h) { evil(h); free(h); }
}
