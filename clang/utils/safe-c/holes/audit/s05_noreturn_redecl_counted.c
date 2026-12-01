#include <stdio.h>
static void die(int c) { printf("die %d\n", c); }
_Noreturn static void die(int c);
static void put(int *__counted_by(n) p, int n, int i, int v) {
  if (__builtin_expect(i < 0 || i >= n, 1)) die(i);
  p[i] = v;
}
int main(int argc, char **argv) {
  (void)argv;
  int a[2] = {5, 6};
  int b[4] = {1, 2, 3, 4};
  put(b, 4, 0, 9);
  put(a, 2, argc + 1, 0x41);
  printf("%d %d %d %d\n", a[0], b[0], b[1], b[2]);
  return 0;
}
