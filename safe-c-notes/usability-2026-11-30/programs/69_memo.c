/* Memoized recursion with a cache passed down, and a lookup table built once. */
#include <stdio.h>
#include <stdint.h>

#define N 91

static uint64_t fib(int n, uint64_t *__counted_by(N) memo) {
  if (n < 2)
    return (uint64_t)n;
  if (memo[n])
    return memo[n];
  memo[n] = fib(n - 1, memo) + fib(n - 2, memo);
  return memo[n];
}

static unsigned collatz_steps(unsigned long n) {
  static _Thread_local unsigned short cache[1024];
  unsigned long start = n;
  unsigned steps = 0;
  while (n != 1) {
    if (n < 1024 && cache[n]) {
      steps += cache[n];
      break;
    }
    n = n % 2 ? 3 * n + 1 : n / 2;
    steps++;
  }
  if (start < 1024)
    cache[start] = (unsigned short)steps;
  return steps;
}

int main(void) {
  uint64_t memo[N] = {0};
  uint64_t f = fib(90, memo);
  unsigned longest = 0, at = 0;
  for (unsigned i = 1; i < 1000; i++) {
    unsigned s = collatz_steps(i);
    if (s > longest) {
      longest = s;
      at = i;
    }
  }
  printf("%llu %u %u\n", (unsigned long long)f, at, longest);
  return f == 2880067194370816120ull && at == 871 && longest == 178 ? 0 : 1;
}
