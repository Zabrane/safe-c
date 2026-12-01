/* one library's struct node */
#include <stdlib.h>
struct node { int a; };
struct node *_Owned _Nullable n1_new(int a) {
  struct node *_Owned _Nullable n = malloc(sizeof *n);
  if (n) n->a = a;
  return n;
}
int n1_get(const struct node *n) { return n->a; }
