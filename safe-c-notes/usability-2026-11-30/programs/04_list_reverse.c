/* Reverse a linked list in place. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};

static struct node *_Owned _Nullable cons(int v, struct node *_Owned _Nullable rest) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n) {
    while (rest) {
      struct node *_Owned _Nullable next = _Take(rest->next);
      free(rest);
      rest = next;
    }
    return NULL;
  }
  n->v = v;
  n->next = rest;
  return n;
}

static struct node *_Owned _Nullable reverse(struct node *_Owned _Nullable cur) {
  struct node *_Owned _Nullable prev = NULL;
  while (cur) {
    struct node *_Owned _Nullable next = _Take(cur->next);
    cur->next = prev;
    prev = cur;
    cur = next;
  }
  return prev;
}

int main(void) {
  struct node *_Owned _Nullable l = NULL;
  for (int i = 0; i < 5; i++)
    l = cons(i, l);
  l = reverse(l);
  int expect = 0, ok = 1;
  while (l) {
    struct node *_Owned _Nullable next = _Take(l->next);
    if (l->v != expect++)
      ok = 0;
    printf("%d ", l->v);
    free(l);
    l = next;
  }
  printf("\n");
  return ok && expect == 5 ? 0 : 1;
}
