/* A FIFO queue as a linked list with a tail pointer for O(1) enqueue. */
#include <stdio.h>
#include <stdlib.h>

struct node {
  int v;
  struct node *_Owned _Nullable next;
};

struct queue {
  struct node *_Owned _Nullable head;
  struct node *_Unchecked _Nullable tail; /* last node of head's list */
};

_Trusted static int enqueue(struct queue *q, int v) {
  struct node *_Owned _Nullable n = calloc(1, sizeof *n);
  if (!n)
    return 0;
  n->v = v;
  struct node *_Unchecked _Nullable last = n;
  if (!q->head) {
    q->head = n;
  } else if (q->tail) {
    q->tail->next = n;
  }
  q->tail = last;
  return 1;
}

static void queue_free(struct queue *_Empties q);

static int dequeue(struct queue *q, int *out) {
  struct node *_Owned _Nullable n = _Take(q->head);
  if (!n)
    return 0;
  *out = n->v;
  q->head = _Take(n->next);
  if (!q->head)
    q->tail = NULL;
  free(n);
  return 1;
}

static void queue_free(struct queue *_Empties q) {
  struct node *_Owned _Nullable n = _Take(q->head);
  while (n) {
    struct node *_Owned _Nullable next = _Take(n->next);
    free(n);
    n = next;
  }
  q->tail = NULL;
}

int main(void) {
  struct queue q = {0};
  int v, sum = 0, order = 1, last = -1;
  for (int i = 0; i < 6; i++)
    if (!enqueue(&q, i)) {
      queue_free(&q);
      return 1;
    }
  while (dequeue(&q, &v)) {
    if (v != last + 1)
      order = 0;
    last = v;
    sum += v;
  }
  queue_free(&q);
  printf("%d\n", sum);
  return order && sum == 15 ? 0 : 1;
}
