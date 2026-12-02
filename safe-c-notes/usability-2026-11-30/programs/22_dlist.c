/* A doubly linked list: push back, remove from the middle, walk backwards. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
  struct node *_Unchecked _Nullable prev;
};

struct dlist {
  struct node *_Owned _Nullable head;
  struct node *_Unchecked _Nullable tail;
};

_Trusted static int push_back(struct dlist *l, int v) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n)
    return 0;
  n->v = v;
  n->prev = l->tail;
  struct node *_Unchecked _Nullable raw = n;
  if (l->tail)
    l->tail->next = n;
  else
    l->head = n;
  l->tail = raw;
  return 1;
}

/* Removes the first node holding v. */
_Trusted static int remove_value(struct dlist *l, int v) {
  for (struct node *_Nullable n = l->head; n; n = n->next) {
    if (n->v != v)
      continue;
    struct node *_Unchecked _Nullable prev = n->prev;
    struct node *_Owned _Nullable next = _Take(n->next);
    if (next)
      next->prev = prev;
    else
      l->tail = prev;
    struct node *_Owned _Nullable self;
    if (prev) {
      self = _Take(prev->next);
      prev->next = next;
    } else {
      self = _Take(l->head);
      l->head = next;
    }
    free(self);
    return 1;
  }
  return 0;
}

_Trusted static int sum_backwards(const struct dlist *l, int *last_seen) {
  int s = 0;
  for (const struct node *_Unchecked _Nullable n = l->tail; n; n = n->prev) {
    s += n->v;
    *last_seen = n->v;
  }
  return s;
}

static void dlist_free(struct dlist *_Empties l) {
  struct node *_Owned _Nullable n = _Take(l->head);
  while (n) {
    struct node *_Owned _Nullable next = _Take(n->next);
    free(n);
    n = next;
  }
  l->tail = NULL;
}

int main(void) {
  struct dlist l = {0};
  for (int i = 1; i <= 5; i++)
    if (!push_back(&l, i)) {
      dlist_free(&l);
      return 1;
    }
  int removed = remove_value(&l, 3) + remove_value(&l, 1) + remove_value(&l, 5) + remove_value(&l, 9);
  int first = 0;
  int s = sum_backwards(&l, &first);
  dlist_free(&l);
  printf("%d %d %d\n", removed, s, first);
  return removed == 3 && s == 6 && first == 2 ? 0 : 1;
}
