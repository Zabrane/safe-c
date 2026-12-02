#include <stdio.h>
struct A { int v[64]; };
struct B { int pad; struct A a; };
union U { struct A a; struct B b; };
static void cp(struct A *d, const struct A *s) { *d = *s; }
int main(void) {
  union U u = {0};
  cp(&u.a, &u.b.a);
  printf("%d\n", u.a.v[0]);
  return 0;
}
