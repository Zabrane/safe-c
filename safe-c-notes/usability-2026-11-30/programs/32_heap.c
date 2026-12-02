/* A binary min-heap priority queue in a fixed array. */
#include <stdio.h>
#include <stddef.h>

#define CAP 32
struct heap {
  int v[CAP];
  size_t n;
};

static void swap(int *a, int *b) {
  int t = *a;
  *a = *b;
  *b = t;
}

static int heap_push(struct heap *h, int x) {
  if (h->n == CAP)
    return 0;
  size_t i = h->n++;
  h->v[i] = x;
  while (i > 0 && h->v[(i - 1) / 2] > h->v[i]) {
    swap(&h->v[(i - 1) / 2], &h->v[i]);
    i = (i - 1) / 2;
  }
  return 1;
}

static int heap_pop(struct heap *h, int *out) {
  if (h->n == 0)
    return 0;
  *out = h->v[0];
  h->v[0] = h->v[--h->n];
  size_t i = 0;
  for (;;) {
    size_t l = 2 * i + 1, r = l + 1, m = i;
    if (l < h->n && h->v[l] < h->v[m])
      m = l;
    if (r < h->n && h->v[r] < h->v[m])
      m = r;
    if (m == i)
      break;
    swap(&h->v[i], &h->v[m]);
    i = m;
  }
  return 1;
}

int main(void) {
  struct heap h = {{0}, 0};
  int in[] = {42, 7, 19, 3, 88, 1, 56, 23};
  for (size_t i = 0; i < sizeof in / sizeof in[0]; i++)
    heap_push(&h, in[i]);
  int prev = -1, x, ok = 1, count = 0;
  while (heap_pop(&h, &x)) {
    if (x < prev)
      ok = 0;
    prev = x;
    count++;
    printf("%d ", x);
  }
  printf("\n");
  return ok && count == 8 && prev == 88 ? 0 : 1;
}
