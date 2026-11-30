#include <stdio.h>
#include <stdlib.h>
struct T { int x; unsigned b : 4; int arr[2]; };
static struct T *id(struct T *t) { return t; }
static int two(void) { return 2; }
int main(void) {
  struct T *_Owned _Nullable p = calloc(2, sizeof(struct T));
  if (!p) return 1;
  struct T *q = p;
  int c = two();
  (void)q; (void)c;
  printf("%d\n", (p + c)->b); free(p);
  return 0;
}
