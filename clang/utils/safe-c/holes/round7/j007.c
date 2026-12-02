#include <stdio.h>
struct T { int x; int y; };
static int two(void) { return 2; }
int main(void) {
  struct T arr[2] = {{1,2},{3,4}};
  struct T *p = arr;
  int c = two();
  struct T t = { (p + c)->x, 0 };
  printf("%d\n", t.x);
  return 0;
}
