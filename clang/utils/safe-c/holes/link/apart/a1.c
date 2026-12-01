/* sees node opaque; uses only the first library */
#include <stdlib.h>
struct node;
struct node *_Owned _Nullable n1_new(int a);
int n1_get(const struct node *n);
int a1(void) {
  struct node *_Owned _Nullable n = n1_new(1);
  if (!n) return 0;
  int v = n1_get(n);
  free(n);
  return v;
}
