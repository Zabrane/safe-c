#include <stdlib.h>
#include <stdio.h>
__int128 big = ((__int128)1 << 64) + 4;
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(__int128 n) { return malloc(n); }
int main(void) {
  char *_Owned _Nullable p = my(((__int128)1 << 64) + 4);
  if (!p) return 1;
  p[100] = 1; printf("%d\n", p[100]);
  free(p);
  return 0;
}
