/* An iterator struct over a linked list, with a filter. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};
struct list {
  struct node *_Owned _Nullable head;
};

struct _View iter {
  const struct node *_Nullable cur;
  int min;
};

static struct iter iter_begin(const struct list *l, int min) {
  struct iter it = {l->head, min};
  return it;
}

/* The next value at least min: 1 and *out, or 0 at the end. */
static int iter_next(struct iter *it, int *out) {
  while (it->cur && it->cur->v < it->min)
    it->cur = it->cur->next;
  if (!it->cur)
    return 0;
  *out = it->cur->v;
  it->cur = it->cur->next;
  return 1;
}

static int push(struct list *l, int v) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n)
    return 0;
  n->v = v;
  n->next = _Take(l->head);
  l->head = n;
  return 1;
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
  for (int i = 1; i <= 10; i++)
    if (!push(&l, i)) {
      list_free(&l);
      return 1;
    }
  int v, sum = 0, count = 0;
  struct iter it = iter_begin(&l, 7);
  while (iter_next(&it, &v)) {
    sum += v;
    count++;
  }
  list_free(&l);
  printf("%d %d\n", count, sum);
  return count == 4 && sum == 34 ? 0 : 1;
}
