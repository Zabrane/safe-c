/* A generic swap and reverse over any element type, with void * and memcpy. */
#include <stdio.h>
#include <string.h>

static void swap_bytes(void *__sized_by(size) a, void *__sized_by(size) b, size_t size) {
  unsigned char tmp[64];
  if (size > sizeof tmp)
    return;
  memcpy(tmp, a, size);
  memcpy(a, b, size);
  memcpy(b, tmp, size);
}

static void reverse(void *__sized_by(n * size) base, size_t n, size_t size) {
  unsigned char *p;
  __unsafe { p = base; }
  for (size_t i = 0; i < n / 2; i++)
    swap_bytes(p + i * size, p + (n - 1 - i) * size, size);
}

struct pair {
  int a;
  double b;
};

int main(void) {
  int ints[] = {1, 2, 3, 4, 5};
  struct pair pairs[] = {{1, 1.5}, {2, 2.5}, {3, 3.5}};
  reverse(ints, 5, sizeof ints[0]);
  reverse(pairs, 3, sizeof pairs[0]);
  printf("%d %d %g\n", ints[0], pairs[0].a, pairs[2].b);
  return ints[0] == 5 && ints[4] == 1 && pairs[0].a == 3 && pairs[2].b == 1.5 ? 0 : 1;
}
