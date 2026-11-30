/* Fixed-size ring buffer of ints. */
#include <stdio.h>
#include <stddef.h>

#define CAP 8

struct ring {
  int data[CAP];
  size_t head, tail, count;
};

static int ring_push(struct ring *r, int v) {
  if (r->count == CAP)
    return 0;
  r->data[r->tail] = v;
  r->tail = (r->tail + 1) % CAP;
  r->count++;
  return 1;
}

static int ring_pop(struct ring *r, int *out) {
  if (r->count == 0)
    return 0;
  *out = r->data[r->head];
  r->head = (r->head + 1) % CAP;
  r->count--;
  return 1;
}

int main(void) {
  struct ring r = {0};
  int sum = 0, v;
  for (int i = 0; i < 12; i++) {
    if (!ring_push(&r, i)) {
      if (ring_pop(&r, &v))
        sum += v;
      ring_push(&r, i);
    }
  }
  while (ring_pop(&r, &v))
    sum += v;
  printf("%d\n", sum);
  return sum == 66 ? 0 : 1;
}
