/* Singly linked list: push front, sum, free. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};
struct list {
  struct node *_Owned _Nullable head;
};

static int push(struct list *l, int v) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n)
    return 0;
  n->v = v;
  n->next = _Take(l->head);
  l->head = n;
  return 1;
}

static int total(const struct list *l) {
  int s = 0;
  for (const struct node *_Nullable n = l->head; n; n = n->next)
    s += n->v;
  return s;
}

static void clear(struct list *_Empties l) {
  while (l->head) {
    struct node *_Owned _Nullable n = _Take(l->head);
    if (!n)
      return;
    l->head = _Take(n->next);
    free(n);
  }
}

int main(void) {
  struct list l = {0};
  for (int i = 1; i <= 10; i++)
    if (!push(&l, i)) {
      clear(&l);
      return 1;
    }
  int s = total(&l);
  printf("%d\n", s);
  clear(&l);
  return s == 55 ? 0 : 1;
}
