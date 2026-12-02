#include <stdio.h>
struct S { unsigned a : 3, b : 5; int x; };
static int idx(void) { return 2; }
int main(void) {
  struct S arr[2] = {0};
  struct S *p = arr;
  printf("%d\n", (p + idx())->x);
  printf("%d\n", arr[0].b);
  return 0;
}
