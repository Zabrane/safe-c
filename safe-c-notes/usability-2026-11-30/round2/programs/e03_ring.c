/* A ring buffer of event structs, as a driver would keep one: static storage,
   put from the "interrupt", get from the main loop. */
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

struct event { uint16_t id; uint8_t kind; uint32_t stamp; };

#define RING_SIZE 8 /* power of two */
__unsafe static struct event ring[RING_SIZE];
__unsafe static unsigned head, tail;

static bool ring_put(const struct event *e) {
  if (head - tail == RING_SIZE)
    return false;
  ring[head % RING_SIZE] = *e;
  head++;
  return true;
}

static bool ring_get(struct event *out) {
  if (head == tail)
    return false;
  *out = ring[tail % RING_SIZE];
  tail++;
  return true;
}

static unsigned ring_count(void) { return head - tail; }

int main(void) {
  struct event e;
  for (uint16_t i = 0; i < 10; i++) {
    e.id = i;
    e.kind = (uint8_t)(i % 3);
    e.stamp = 1000u + i;
    bool ok = ring_put(&e);
    if (ok != (i < RING_SIZE))
      return 1;
  }
  if (ring_count() != RING_SIZE)
    return 1;
  unsigned sum = 0;
  for (int i = 0; i < 3; i++) {
    if (!ring_get(&e))
      return 1;
    sum += e.id;
  }
  e.id = 100;
  if (!ring_put(&e))
    return 1;
  while (ring_get(&e)) {
    printf("%u:%u ", (unsigned)e.id, (unsigned)e.stamp);
    sum += e.id;
  }
  printf("\n");
  return sum == 0 + 1 + 2 + 3 + 4 + 5 + 6 + 7 + 100 ? 0 : 1;
}
