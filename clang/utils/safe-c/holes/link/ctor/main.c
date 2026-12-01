/* sees handle opaque; a constructor runs the evil flow, which could happen
   before any file's startup check, so it must not compile unless '__unsafe' */
#include "op.h"
void evil(struct handle *h);
__attribute__((constructor)) static void early(void) {
  struct handle *_Owned _Nullable h = handle_new(3);
  if (!h) return;
  evil(h);
  handle_free(h);
}
int main(void) { return 0; }
