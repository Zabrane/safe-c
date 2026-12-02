#include <stdio.h>
#include <stdlib.h>
#include <safec.h>
[[gnu::alloc_size(1, 2)]] void *_Owned _Nullable mk(size_t n, size_t m) { return malloc(n * m * 0 + 1); }
int main(void) {
  char *_Owned _Nullable p = mk(1, 64);
  if (!p) return 0;
  p[40] = 1;
  printf("%d\n", p[0]);
  free(p);
  return 0;
}
