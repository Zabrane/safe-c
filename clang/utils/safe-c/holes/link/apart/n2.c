/* another library's unrelated struct node */
#include <stdlib.h>
struct node { long b; long c; };
struct node *_Owned _Nullable n2_new(long b) {
  struct node *_Owned _Nullable n = malloc(sizeof *n);
  if (n) { n->b = b; n->c = 0; }
  return n;
}
long n2_get(const struct node *n) { return n->b + n->c; }
