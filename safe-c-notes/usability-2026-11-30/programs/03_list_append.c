/* Linked list: append at the tail by walking to the end. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};
struct list {
  struct node *_Owned _Nullable head;
};

static int append(struct list *l, int v) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n)
    return 0;
  n->v = v;
  n->next = NULL;
  if (!l->head) {
    l->head = n;
    return 1;
  }
  struct node *_Nullable cur = l->head;
  while (cur && cur->next)
    cur = cur->next;
  if (!cur) {
    free(n);
    return 0;
  }
  if (!cur->next) {
    cur->next = n;
    return 1;
  }
  free(n); /* not reached: the loop stops at the last node */
  return 0;
}

static void list_free(struct list *_Empties l) {
  struct node *_Owned _Nullable n = _Take(l->head);
  while (n) {
    struct node *_Owned _Nullable next = _Take(n->next);
    free(n);
    n = next;
  }
}

int main(void) {
  struct list l = {0};
  for (int i = 0; i < 5; i++)
    if (!append(&l, i * 10)) {
      list_free(&l);
      return 1;
    }
  int expect = 0, ok = 1;
  for (const struct node *_Nullable n = l.head; n; n = n->next) {
    printf("%d ", n->v);
    if (n->v != expect)
      ok = 0;
    expect += 10;
  }
  printf("\n");
  list_free(&l);
  return ok ? 0 : 1;
}
