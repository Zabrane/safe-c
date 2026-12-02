#include <stdio.h>
#include <stdlib.h>
#include <safec.h>
[[gnu::alloc_size(1)]] void *_Owned _Nullable mk(size_t n) { n = n < 16 ? n : 16; return malloc(n); }
int main(void) {
  char *_Owned _Nullable p = mk(64);
  if (!p) return 0;
  p[40] = 1;
  printf("%d\n", p[0]);
  free(p);
  return 0;
}
