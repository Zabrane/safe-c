#include <stdio.h>
#include "op.h"
void evil(struct handle *h);
int main(void) {
  struct handle *_Owned _Nullable h = handle_new(3);
  if (!h) return 1;
  evil(h);
  printf("%d\n", handle_get(h));
  handle_free(h);
  return 0;
}
