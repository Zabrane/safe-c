#include <stdio.h>
#pragma pack(1)
struct S { char c; int x; };
#pragma pack()
static int rd(const int *p) { return *p; }
int main(void) {
  struct S s = {1, 2};
  printf("%zu %d\n", sizeof s, rd(&s.x));
  return 0;
}
