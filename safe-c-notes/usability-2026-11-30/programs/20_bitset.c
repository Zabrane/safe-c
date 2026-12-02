/* A fixed bitset: set, clear, test, count. */
#include <stdint.h>
#include <stdio.h>

#define BITS 256
struct bitset {
  uint64_t w[BITS / 64];
};

static void bs_set(struct bitset *b, unsigned i) { b->w[i / 64] |= (uint64_t)1 << (i % 64); }
static void bs_clear(struct bitset *b, unsigned i) { b->w[i / 64] &= ~((uint64_t)1 << (i % 64)); }
static int bs_test(const struct bitset *b, unsigned i) { return (b->w[i / 64] >> (i % 64)) & 1; }
static int bs_count(const struct bitset *b) {
  int n = 0;
  for (int i = 0; i < BITS / 64; i++)
    for (uint64_t x = b->w[i]; x; x &= x - 1)
      n++;
  return n;
}

int main(void) {
  struct bitset b = {{0}};
  for (unsigned i = 0; i < BITS; i += 3)
    bs_set(&b, i);
  bs_clear(&b, 0);
  bs_clear(&b, 255);
  int n = bs_count(&b);
  printf("%d %d %d\n", n, bs_test(&b, 3), bs_test(&b, 4));
  return n == 84 && bs_test(&b, 3) && !bs_test(&b, 4) ? 0 : 1;
}
