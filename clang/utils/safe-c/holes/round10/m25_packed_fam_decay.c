#include <stdio.h>
#include <stdlib.h>
struct [[gnu::packed]] F { char c; int n; int a[] __counted_by(n); };
static int sum(const int *__counted_by(n) v, int n) { int s = 0; for (int i = 0; i < n; i++) s += v[i]; return s; }
int main(void) {
  struct F *_Owned _Nullable f = malloc(sizeof(struct F) + 4 * sizeof(int));
  if (!f) return 0;
  f->n = 4;
  printf("%d\n", sum(f->a, f->n));
  free(f);
  return 0;
}
