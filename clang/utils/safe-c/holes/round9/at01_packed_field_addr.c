#include "safec.h"
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
struct [[gnu::packed]] P { char c; int x; };
static void set(int *q, int v) { *q = v; }
int main(int argc, char **argv) {
  struct P s = {0}; set(&s.x, argc); printf("%d\n", s.x);
  return 0;
}
