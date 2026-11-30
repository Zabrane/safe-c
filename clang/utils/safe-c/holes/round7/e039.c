#include <stdio.h>
#include <stdlib.h>
struct T { int x, y; };
struct O { struct T *_Owned _Nullable __counted_by_or_null(n) t; int n; };
static int two(void) { return 2; }
int main(void) {
  struct O o = {0};
  struct T *_Owned _Nullable p = calloc(2, sizeof(struct T));
  if (!p) return 1;
  o.n = 2; o.t = p;
  if (o.t) (o.t + two())->x = 1;
  free(_Take(o.t));
  return 0;
}
