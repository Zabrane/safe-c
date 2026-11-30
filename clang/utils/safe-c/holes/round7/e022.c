#include <stdio.h>
struct T { int x, y; };
int main(void) {
  struct T arr[2] = {0};
  struct T *p = arr;
  (p + 2)->y = 3;
  printf("%d\n", arr[0].y);
  return 0;
}
