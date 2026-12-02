#include <stdlib.h>
struct person { int age; };
_Trusted static int by_age(const void *a, const void *b) {
  const struct person *__single x = a, *__single y = b;
  return (x->age > y->age) - (x->age < y->age);
}
int main(void) { struct person p[2] = {{2},{1}}; qsort(p, 2, sizeof p[0], by_age); return 0; }
