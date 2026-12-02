/* Split a path on '/' into separately allocated strings. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_PARTS 8
struct parts {
  char *_Owned _Nullable __null_terminated v[MAX_PARTS];
  size_t n;
};

static void parts_free(struct parts *p) {
  for (size_t i = 0; i < MAX_PARTS; i++)
    free(_Take(p->v[i]));
  p->n = 0;
}

static int split(struct parts *out, const char *text, char sep) {
  size_t len = strlen(text), start = 0;
  const char *s = __null_terminated_to_indexable(text);
  for (size_t i = 0; i <= len; i++) {
    if (i < len && s[i] != sep)
      continue;
    if (i > start) {
      if (out->n == MAX_PARTS)
        return 0;
      char *_Owned _Nullable __null_terminated piece = strndup(s + start, i - start);
      if (!piece)
        return 0;
      out->v[out->n++] = piece;
    }
    start = i + 1;
  }
  return 1;
}

int main(void) {
  struct parts p = {0};
  int ok = split(&p, "/usr/local//share/doc/", '/');
  ok = ok && p.n == 4;
  for (size_t i = 0; i < p.n; i++) {
    const char *_Nullable __null_terminated s = p.v[i];
    if (s)
      puts(s);
  }
  const char *_Nullable __null_terminated last = p.n ? p.v[p.n - 1] : NULL;
  ok = ok && last && strcmp(last, "doc") == 0;
  parts_free(&p);
  return ok ? 0 : 1;
}
