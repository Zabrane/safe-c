/* Keep a linked list sorted: insert each value at its place. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};

static void list_free(struct node *_Owned _Nullable n);

/* Inserts n into the sorted list and returns the new head. */
static struct node *_Owned insert(struct node *_Owned _Nullable head, struct node *_Owned n) {
  if (!head || n->v <= head->v) {
    list_free(_Take(n->next));
    n->next = head;
    return n;
  }
  head->next = insert(_Take(head->next), n);
  return head;
}

static void list_free(struct node *_Owned _Nullable n) {
  while (n) {
    struct node *_Owned _Nullable next = _Take(n->next);
    free(n);
    n = next;
  }
}

int main(void) {
  int in[] = {5, 2, 8, 1, 9, 3, 5};
  struct node *_Owned _Nullable head = NULL;
  for (size_t i = 0; i < sizeof in / sizeof in[0]; i++) {
    struct node *_Owned _Nullable n = calloc(1, sizeof *n);
    if (!n) {
      list_free(head);
      return 1;
    }
    n->v = in[i];
    head = insert(head, n);
  }
  int prev = 0, ok = 1, count = 0;
  for (const struct node *_Nullable n = head; n; n = n->next) {
    if (n->v < prev)
      ok = 0;
    prev = n->v;
    count++;
    printf("%d ", n->v);
  }
  printf("\n");
  list_free(head);
  return ok && count == 7 ? 0 : 1;
}
