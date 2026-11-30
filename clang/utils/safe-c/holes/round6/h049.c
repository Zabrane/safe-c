#include <stdio.h>
#include <stdlib.h>
#include <safec.h>
[[gnu::alloc_size(1)]] void *_Owned _Nullable mk(size_t n) { return malloc(n * 2); }
int main(void) {
  char *_Owned _Nullable p = mk(((size_t)1 << 63) + 4);
  if (!p) return 0;
  p[12] = 1;
  printf("%d\n", p[0]);
  free(p);
  return 0;
}
