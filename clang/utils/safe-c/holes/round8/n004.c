#include <stdio.h>
#include <stdlib.h>
struct T { int x, y; };
void *_Owned _Nullable my(size_t a, size_t b);
[[gnu::alloc_size(2)]] void *_Owned _Nullable my(size_t a, size_t b);
int main(void){ char *_Owned _Nullable p = my(2, 16); if(!p) return 1; p[10]=1; printf("%d\n", p[10]); free(p); return 0; }
[[gnu::alloc_size(1)]] void *_Owned _Nullable my(size_t a, size_t b) { return malloc(a); }
