#include <stdio.h>
struct A { int v[64]; };
struct B { int pad; struct A a; };
union U { struct A a; struct B b; };
int main(void) {
  union U u = {0};
  u.a = u.b.a;
  printf("%d\n", u.a.v[0]);
  return 0;
}
