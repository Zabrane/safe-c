#include <stdlib.h>
#include <stdio.h>
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(unsigned char n) { return calloc(n, 1); }
[[gnu::alloc_size(1)]] void *_Owned _Nullable my2(size_t n) { return my(n); }
int main(void) {
  char *_Owned _Nullable p = my2(260);
  if (!p) return 1;
  p[100] = 1; printf("%d\n", p[100]);
  free(p);
  return 0;
}
