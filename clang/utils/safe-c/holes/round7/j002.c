#include <stdio.h>
#include <stdatomic.h>
#include <stdlib.h>
struct T { _Atomic int a; int b; };
static int two(void) { return 2; }
int main(void) {
  struct T *_Owned _Nullable p = calloc(2, sizeof(struct T));
  if (!p) return 1;
  atomic_store(&(p + two())->a, 1);
  free(p);
  return 0;
}
