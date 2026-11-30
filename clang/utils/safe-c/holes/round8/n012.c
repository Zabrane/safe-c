#include <stdio.h>
#include <stdlib.h>
[[gnu::alloc_size(2)]] void *_Owned _Nullable my(size_t a, size_t b);
static int use(void){ int *_Owned _Nullable p = my(1, 4 * sizeof(int)); if(!p) return 1; p[3] = 7; int r = p[3]; free(p); return r; }
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(size_t a, size_t b) { return calloc(a, 1); }
int main(void){ printf("%d\n", use()); return 0; }
