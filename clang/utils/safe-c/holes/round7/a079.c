#include <stdlib.h>
#include <stdio.h>
[[gnu::alloc_size(1)]] void *_Owned _Nullable in(_Bool n) { return calloc(n, 1); }
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(size_t n) { return in(n); }
int main(void) {
  char *_Owned _Nullable p = my(8);
  if (!p) return 1;
  p[6] = 1; printf("%d\n", p[6]);
  free(p);
  return 0;
}
