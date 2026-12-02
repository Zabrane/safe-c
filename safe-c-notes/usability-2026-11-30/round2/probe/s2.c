/* A char array inside a local struct, passed to a function that takes a string. */
#include <stdio.h>
#include <string.h>
struct logbuf { char text[32]; int n; };
static int has_x(const char *s _Noescape) { return strchr(s, 'x') != NULL; }
int main(void) {
  char plain[32] = "box";
  struct logbuf b = {"box", 0};
  int a = has_x(plain);     /* accepted */
  int c = has_x(b.text);    /* rejected: "the function could change it after that" */
  size_t n = strlen(b.text);/* accepted */
  printf("%d %d %zu\n", a, c, n);
  return 0;
}
