#include <stdio.h>
struct S { unsigned a : 3, b : 5; };
static int idx(void) { return 5; }
int main(void) {
  struct S arr[2] = {0};
  struct S *p = arr;
  (p + idx())->b++;
  printf("%d\n", arr[0].b);
  return 0;
}
