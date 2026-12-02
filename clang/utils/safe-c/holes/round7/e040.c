#include <stdio.h>
struct T { int x, y; };
static int two(void) { return 2; }
static int get(struct T *__counted_by(n) p, int n, int i) { return (p + i)->y; }
int main(void) {
  struct T arr[2] = {{1, 2}, {3, 4}};
  printf("%d\n", get(arr, 2, two()));
  return 0;
}
