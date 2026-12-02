/* Passing a table of strings to a function. */
#include <stdio.h>
static int count_a(const char *const *__counted_by(n) v, int n) {
  int c = 0;
  for (int i = 0; i < n; i++)
    if (*v[i] == 'a')
      c++;
  return c;
}
struct names { const char *_Static v[3]; };
static int count_b(const struct names *t) {
  int c = 0;
  for (int i = 0; i < 3; i++)
    if (*t->v[i] == 'a')
      c++;
  return c;
}
int main(void) {
  static const char *const names[] = {"ada", "bob", "amy"};
  struct names t = {{"ada", "bob", "amy"}};
  printf("%d %d\n", count_a(names, 3), count_b(&t));
  return 0;
}
