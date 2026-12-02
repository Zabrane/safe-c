#include <stdio.h>
#include <string.h>
struct _View wv { char *__counted_by(n) p; size_t n; };
static size_t f(const char *__null_terminated s _Noescape, const struct wv *w) {
  if (w->n) w->p[w->n - 1] = 'x';
  return strlen(s);
}
int main(void) {
  char buf[8] = "abcdefg";
  struct wv w = {buf, 8};
  printf("%zu\n", f(buf, &w));
  return 0;
}
