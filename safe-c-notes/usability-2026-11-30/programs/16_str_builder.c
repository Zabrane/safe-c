/* A string builder written by hand: append, grow, terminate. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct builder {
  size_t cap;
  char *_Owned _Nullable __counted_by(cap) p;
  size_t len;
};

static int sb_reserve(struct builder *b, size_t extra) {
  size_t need = b->len + extra + 1;
  if (b->p && need <= b->cap)
    return 1;
  size_t cap = need * 2;
  char *_Owned _Nullable bigger = calloc(cap, 1);
  if (!bigger)
    return 0;
  if (b->p)
    memcpy(bigger, b->p, b->len);
  free(_Take(b->p));
  _Set(b->p, b->cap, bigger, cap);
  return 1;
}

static int sb_append(struct builder *b, const char *s) {
  size_t n = strlen(s);
  if (!sb_reserve(b, n) || !b->p)
    return 0;
  memcpy(b->p + b->len, __null_terminated_to_indexable(s), n);
  b->len += n;
  b->p[b->len] = '\0';
  return 1;
}

static void sb_free(struct builder *_Empties b) {
  free(_Take(b->p));
  b->len = 0;
}

int main(void) {
  struct builder b = {0};
  static const char *const parts[] = {"alpha", ", ", "beta", ", ", "gamma"};
  for (size_t i = 0; i < 5; i++)
    if (!sb_append(&b, parts[i])) {
      sb_free(&b);
      return 1;
    }
  int ok = b.p && strcmp(b.p, "alpha, beta, gamma") == 0 && b.len == 18;
  if (b.p)
    puts(b.p);
  sb_free(&b);
  return ok ? 0 : 1;
}
