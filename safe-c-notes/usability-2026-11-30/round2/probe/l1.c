/* Removing from a list through a pointer to the link. */
#include <stdlib.h>
struct item { int key; struct item *_Owned _Nullable next; };
struct list { struct item *_Owned _Nullable head; };
static void item_free(struct item *_Owned _Nullable it) {
  if (!it)
    return;
  item_free(_Take(it->next));
  free(it);
}
static int list_remove(struct list *l, int key) {
  struct item *_Owned _Nullable *link = &l->head;   /* "this holds pointers that are not owners" */
  while (*link) {
    if ((*link)->key == key) {
      struct item *_Owned _Nullable dead = _Take(*link);
      if (!dead)
        return 0;
      *link = _Take(dead->next);
      item_free(dead);
      return 1;
    }
    link = &(*link)->next;
  }
  return 0;
}
int main(void) {
  struct list l = {0};
  l.head = calloc(1, sizeof *l.head);
  int r = list_remove(&l, 0);
  item_free(_Take(l.head));
  return r ? 0 : 1;
}
