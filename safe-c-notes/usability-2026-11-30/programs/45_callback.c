/* for_each over an array with a callback and a context pointer. */
#include <stdio.h>
#include <stddef.h>

typedef void (*visit_fn)(int value, void *ctx);

static void for_each(const int *__counted_by(n) a, size_t n, visit_fn fn, void *ctx) {
  for (size_t i = 0; i < n; i++)
    fn(a[i], ctx);
}

struct stats {
  int min, max;
  long sum;
};

_Trusted static void add_stats(int value, void *ctx) {
  struct stats *__single s;
  __unsafe { s = ctx; }
  if (value < s->min)
    s->min = value;
  if (value > s->max)
    s->max = value;
  s->sum += value;
}

_Trusted static void count_even(int value, void *ctx) {
  int *__single n;
  __unsafe { n = ctx; }
  if (value % 2 == 0)
    (*n)++;
}

int main(void) {
  int a[] = {4, 9, -2, 7, 12, 5};
  struct stats s = {a[0], a[0], 0};
  int even = 0;
  for_each(a, 6, add_stats, &s);
  for_each(a, 6, count_even, &even);
  printf("%d %d %ld %d\n", s.min, s.max, s.sum, even);
  return s.min == -2 && s.max == 12 && s.sum == 35 && even == 3 ? 0 : 1;
}
