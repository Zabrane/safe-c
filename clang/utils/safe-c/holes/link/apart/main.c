/* two libraries each define their own struct node; no file connects them */
#include <stdio.h>
int a1(void);
long a2(void);
int main(void) {
  printf("%d\n", a1() + (int)a2());
  return 0;
}
