#include <stdlib.h>
#include <stdio.h>
static int wr(void *_Nullable cookie, const char *__counted_by(n) b, int n) { int *_Nullable p = cookie; if (p) p[0] += n; return n; }
int main(void) {
  int count = 0;
  FILE *_Owned _Nullable f = funopen(&count, NULL, wr, NULL, NULL);
  if (!f) return 1;
  fputs("x", f); fclose(f);
  return 0;
}
