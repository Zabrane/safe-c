#include <stdio.h>
struct T { int x, y; };
static int two(void) { return 2; }
int main(void) {
  struct T arr[2] = {0};
  struct T *p = arr;
  int c = two();
  (&arr[0] + c)->y = 3;
  printf("%d\n", arr[0].y);
  return 0;
}
