#include <stdio.h>
#include <stdlib.h>
struct N { char *_Owned _Nullable buf; int v; };
static int two(void) { return 2; }
int main(void) {
  struct N *_Owned _Nullable p = calloc(2, sizeof(struct N));
  if (!p) return 1;
  int c = two();
  if (!(p + c)->buf) (p + c)->buf = calloc(4, 1);
  for (int i = 0; i < 2; i++) free(_Take(p[i].buf));
  free(p);
  return 0;
}
