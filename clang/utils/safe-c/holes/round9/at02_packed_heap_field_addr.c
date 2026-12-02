#include "safec.h"
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
struct [[gnu::packed]] P { char c; long x; };
int main(int argc, char **argv) {
  struct P *_Owned _Nullable s = calloc(1, sizeof(struct P)); if (!s) return 1; long *q = &s->x; *q = argc; printf("%ld\n", s->x); free(s);
  return 0;
}
