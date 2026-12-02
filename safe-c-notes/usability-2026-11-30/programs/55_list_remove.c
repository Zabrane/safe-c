/* Remove every matching node from a linked list with a pointer to the link. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};

static struct node *_Owned _Nullable push(struct node *_Owned _Nullable head, int v) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n)
    return head;
  n->v = v;
  n->next = head;
  return n;
}

/* The pointer-to-link loop is not accepted (the link may not be moved), so this recurses. */
static struct node *_Owned _Nullable remove_if_odd(struct node *_Owned _Nullable head, int *removed) {
  if (!head)
    return NULL;
  struct node *_Owned _Nullable rest = remove_if_odd(_Take(head->next), removed);
  if (head->v % 2) {
    free(head);
    (*removed)++;
    return rest;
  }
  head->next = rest;
  return head;
}

int main(void) {
  struct node *_Owned _Nullable head = NULL;
  for (int i = 1; i <= 9; i++)
    head = push(head, i);
  int removed = 0;
  head = remove_if_odd(head, &removed);
  int sum = 0;
  while (head) {
    struct node *_Owned _Nullable next = _Take(head->next);
    sum += head->v;
    free(head);
    head = next;
  }
  printf("%d %d\n", removed, sum);
  return removed == 5 && sum == 20 ? 0 : 1;
}
