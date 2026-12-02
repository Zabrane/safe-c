#include <stdlib.h>
#include <stdio.h>
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(size_t a, size_t b) { return malloc(a); }
[[gnu::alloc_size(1,2)]] void *_Owned _Nullable my(size_t a, size_t b);
int main(void) {
  char *_Owned _Nullable p = my(2, 8);
  if (!p) return 1;
  p[6] = 1; printf("%d\n", p[6]);
  free(p);
  return 0;
}
