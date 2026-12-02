#include <stdlib.h>
#include <stdio.h>
[[gnu::alloc_size(1,2)]] void *_Owned _Nullable in(unsigned char a, size_t b) { return calloc(a, b); }
[[gnu::alloc_size(1,2)]] void *_Owned _Nullable my(size_t a, size_t b) { return in(a, b); }
int main(void) {
  char *_Owned _Nullable p = my(257, 1);
  if (!p) return 1;
  p[100] = 1; printf("%d\n", p[100]);
  free(p);
  return 0;
}
