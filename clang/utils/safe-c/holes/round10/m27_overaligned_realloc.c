#include <stdio.h>
#include <stdlib.h>
struct [[gnu::aligned(256)]] A { long x; };
int main(void) {
  struct A *_Owned _Nullable p = calloc(1, sizeof(struct A));
  if (!p) return 0;
  struct A *_Owned _Nullable q = realloc(p, 3 * sizeof(struct A));
  if (!q) return 0;
  q[1].x = 3; printf("%ld\n", q[1].x); free(q); return 0;
}
