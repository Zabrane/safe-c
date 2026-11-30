#include <stdio.h>
#include <stdlib.h>
struct T { int x, y; };
static int idx(void) { return 2; }
int main(void) {
  struct T *_Owned _Nullable p = calloc(2, sizeof(struct T));
  if (!p) return 1;
  (p + idx())->y = 3;
  printf("%d\n", p[0].y);
  free(p);
  return 0;
}
