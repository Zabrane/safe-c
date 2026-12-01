#include <stdlib.h>
#include <stdio.h>
struct [[gnu::aligned(256)]] A { long x; };
int main(void) {
  struct A *_Owned _Nullable p = malloc(sizeof(struct A));
  if (!p) return 0;
  p->x = 3; printf("%ld\n", p->x); free(p); return 0;
}
