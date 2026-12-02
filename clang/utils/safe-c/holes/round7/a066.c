#include <stdlib.h>
#include <stdio.h>
[[gnu::alloc_size(1)]] void *_Owned _Nullable in(unsigned n) { return calloc(n, 1); }
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(size_t n) { return in(n); }
size_t big(void) { return ((size_t)1 << 32) + 4; }
int main(void) {
  char *_Owned _Nullable p = my(big());
  if (!p) return 1;
  p[100] = 1; printf("%d\n", p[100]);
  free(p);
  return 0;
}
