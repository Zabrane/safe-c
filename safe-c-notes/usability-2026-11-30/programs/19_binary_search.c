/* Binary search: by index, and returning a pointer to the element. */
#include <stdio.h>
#include <stddef.h>

static long search(const int *__counted_by(n) a, size_t n, int key) {
  size_t lo = 0, hi = n;
  while (lo < hi) {
    size_t mid = lo + (hi - lo) / 2;
    if (a[mid] == key)
      return (long)mid;
    if (a[mid] < key)
      lo = mid + 1;
    else
      hi = mid;
  }
  return -1;
}

static const int *_Nullable find(const int *__counted_by(n) a, size_t n, int key) {
  long i = search(a, n, key);
  return i < 0 ? NULL : &a[i];
}

int main(void) {
  int a[] = {1, 3, 5, 7, 9, 11, 13};
  size_t n = sizeof a / sizeof a[0];
  long i = search(a, n, 9);
  long j = search(a, n, 4);
  const int *_Nullable p = find(a, n, 13);
  printf("%ld %ld %d\n", i, j, p ? *p : -1);
  return i == 4 && j == -1 && p && *p == 13 ? 0 : 1;
}
