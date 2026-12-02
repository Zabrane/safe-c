/* A fixed pool of nodes linked by index, with a free list: a list without malloc. */
#include <stdio.h>

#define POOL_SIZE 16
#define NONE (-1)

struct node {
  int value;
  int next;
};

struct pool {
  struct node nodes[POOL_SIZE];
  int free_head;
  int list_head;
};

static void pool_init(struct pool *p) {
  for (int i = 0; i < POOL_SIZE; i++) {
    p->nodes[i].value = 0;
    p->nodes[i].next = i + 1 < POOL_SIZE ? i + 1 : NONE;
  }
  p->free_head = 0;
  p->list_head = NONE;
}

static int pool_push(struct pool *p, int value) {
  int i = p->free_head;
  if (i == NONE)
    return 0;
  p->free_head = p->nodes[i].next;
  p->nodes[i].value = value;
  p->nodes[i].next = p->list_head;
  p->list_head = i;
  return 1;
}

static int pool_remove(struct pool *p, int value) {
  int prev = NONE;
  for (int i = p->list_head; i != NONE; prev = i, i = p->nodes[i].next) {
    if (p->nodes[i].value != value)
      continue;
    if (prev == NONE)
      p->list_head = p->nodes[i].next;
    else
      p->nodes[prev].next = p->nodes[i].next;
    p->nodes[i].next = p->free_head;
    p->free_head = i;
    return 1;
  }
  return 0;
}

int main(void) {
  struct pool p;
  pool_init(&p);
  int pushed = 0;
  for (int i = 0; i < 20; i++)
    pushed += pool_push(&p, i);
  int removed = pool_remove(&p, 0) + pool_remove(&p, 15) + pool_remove(&p, 7) + pool_remove(&p, 99);
  pushed += pool_push(&p, 100);
  int sum = 0;
  for (int i = p.list_head; i != NONE; i = p.nodes[i].next)
    sum += p.nodes[i].value;
  printf("%d %d %d\n", pushed, removed, sum);
  return pushed == 17 && removed == 3 && sum == 198 ? 0 : 1;
}
