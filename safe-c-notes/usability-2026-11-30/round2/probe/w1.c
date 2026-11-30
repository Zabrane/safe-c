/* The usual "p = next(p)" loop over a nullable result. */
#include <stdio.h>
static const char *_Nullable next_word(const char *p) {
  while (*p && *p != ' ')
    p++;
  if (!*p)
    return NULL;
  p++;
  return p;
}
int main(void) {
  const char *__null_terminated _Nullable p = "a bc def";
  int n = 0;
  while ((p = next_word(p)) != NULL)   /* p is non-null on every entry to the call */
    n++;
  printf("%d\n", n);
  return n == 2 ? 0 : 1;
}
