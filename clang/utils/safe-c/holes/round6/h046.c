#include <stdio.h>
#include <stdlib.h>
#include <safec.h>
[[gnu::alloc_size(2)]] void *_Owned _Nullable b(size_t k, size_t n) { return malloc(n); }
[[gnu::alloc_size(1)]] void *_Owned _Nullable a(size_t n) { return b(n, 4); }
int main(void) {
  char *_Owned _Nullable p = a(64);
  if (!p) return 0;
  p[40] = 1;
  printf("%d\n", p[0]);
  free(p);
  return 0;
}
