/* vec.h: a growing array of ints, filtered and summed. */
#include <stdio.h>
#define VEC_NAME ints
#define VEC_TYPE int
#include "vec.h"

int main(void) {
  struct ints v = {0};
  for (int i = 0; i < 50; i++)
    if (!ints_add(&v, i * i)) {
      ints_free(&v);
      return 1;
    }
  long even = 0;
  for (size_t i = 0; i < v.len; i++) {
    int x;
    if (ints_get(&v, i, &x) && x % 2 == 0)
      even += x;
  }
  int *_Nullable last = ints_at(&v, v.len - 1);
  int l = last ? *last : -1;
  ints_free(&v);
  printf("%ld %d\n", even, l);
  return even == 19600 && l == 2401 ? 0 : 1;
}
