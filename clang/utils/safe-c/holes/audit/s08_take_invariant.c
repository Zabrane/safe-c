#include "safec.h"
#include <stdlib.h>
#include <stdio.h>
struct v { size_t cap; char *_Owned _Nullable __counted_by(cap) p; size_t len; } _Invariant(len <= cap);
char g(struct v *v, const char *__counted_by(10) buf) {
  free(_Take(v->p));
  if (v->cap < 10)
    return buf[v->cap - v->len];
  return 0;
}
int init(struct v *v) {
  char *_Owned _Nullable p = calloc(8, 1);
  if (!p) return 0;
  free(_Take(v->p));
  if (v->len > 8) { free(p); return 0; }
  _Set(v->p, v->cap, p, 8);
  if (v->cap < 5) return 0;
  v->len = 5;
  return 1;
}
int main(void) {
  struct v *_Owned _Nullable v = calloc(1, sizeof(struct v));
  if (!v) return 1;
  if (!init(v)) { free(_Take(v->p)); free(v); return 1; }
  char buf[10] = "abcdefghi";
  printf("%d\n", g(v, buf));
  free(_Take(v->p));
  free(v);
  return 0;
}
