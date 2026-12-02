/* "Whichever list is left": one of two owners, picked with ?:. */
#include <stdlib.h>
struct node { int v; struct node *_Owned _Nullable next; };
static void node_free(struct node *_Owned _Nullable n) {
  if (!n)
    return;
  node_free(_Take(n->next));
  free(n);
}
/* One of a and b is null. */
static struct node *_Owned _Nullable rest_of(struct node *_Owned _Nullable a, struct node *_Owned _Nullable b) {
  struct node *_Owned _Nullable rest = a ? a : b;  /* "moved: this is a borrow, not an owner" */
  return rest;
}
int main(void) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  node_free(rest_of(NULL, n));
  return 0;
}
