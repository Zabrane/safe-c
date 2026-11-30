/* Sieve of Eratosthenes over a heap array. */
#include <stdio.h>
#include <stdlib.h>

static int count_primes(size_t limit, size_t *largest) {
  unsigned char *_Owned _Nullable composite = calloc(limit + 1, 1);
  if (!composite)
    return -1;
  int count = 0;
  for (size_t i = 2; i <= limit; i++) {
    if (composite[i])
      continue;
    count++;
    *largest = i;
    for (size_t j = i * i; j <= limit; j += i)
      composite[j] = 1;
  }
  free(composite);
  return count;
}

int main(void) {
  size_t largest = 0;
  int n = count_primes(10000, &largest);
  printf("%d %zu\n", n, largest);
  return n == 1229 && largest == 9973 ? 0 : 1;
}
