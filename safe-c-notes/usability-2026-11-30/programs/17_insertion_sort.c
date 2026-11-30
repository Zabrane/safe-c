/* Insertion sort over an array passed with its length. */
#include <stdio.h>
#include <stddef.h>

static void sort(int *__counted_by(n) a, size_t n) {
  for (size_t i = 1; i < n; i++) {
    int key = a[i];
    size_t j = i;
    while (j > 0 && a[j - 1] > key) {
      a[j] = a[j - 1];
      j--;
    }
    a[j] = key;
  }
}

static int is_sorted(const int *__counted_by(n) a, size_t n) {
  for (size_t i = 1; i < n; i++)
    if (a[i - 1] > a[i])
      return 0;
  return 1;
}

int main(void) {
  int a[] = {9, 3, 7, 1, 8, 2, 5, 4, 6, 0};
  size_t n = sizeof a / sizeof a[0];
  sort(a, n);
  for (size_t i = 0; i < n; i++)
    printf("%d ", a[i]);
  printf("\n");
  return is_sorted(a, n) && a[0] == 0 && a[9] == 9 ? 0 : 1;
}
