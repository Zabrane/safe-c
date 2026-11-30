/* A growing list of heap strings (strdup), sorted, printed and freed. */
#include <stdio.h>
#include <string.h>
#define VEC_NAME names
#define VEC_TYPE char *_Owned _Nullable __null_terminated
#define VEC_BORROW char *_Nullable __null_terminated
#define VEC_OWNED 1
#include "vec.h"

static void sort_names(struct names *v) {
  if (!v->p)
    return;
  for (size_t i = 1; i < v->len; i++)
    for (size_t j = i; j > 0; j--) {
      const char *_Nullable __null_terminated a = names_at(v, j - 1);
      const char *_Nullable __null_terminated b = names_at(v, j);
      if (!a || !b || strcmp(a, b) <= 0)
        break;
      char *_Owned _Nullable x = names_take(v, j - 1);
      char *_Owned _Nullable y = names_take(v, j);
      v->p[j - 1] = y;
      v->p[j] = x;
    }
}

int main(void) {
  static const char *const input[] = {"pear", "apple", "fig", "banana"};
  struct names v = {0};
  for (size_t i = 0; i < 4; i++) {
    char *_Owned _Nullable __null_terminated copy = strdup(input[i]);
    if (!copy || !names_add(&v, copy)) {
      names_free(&v);
      return 1;
    }
  }
  sort_names(&v);
  const char *_Nullable __null_terminated first = names_at(&v, 0);
  int ok = first && strcmp(first, "apple") == 0;
  for (size_t i = 0; i < v.len; i++) {
    const char *_Nullable __null_terminated s = names_at(&v, i);
    if (s)
      puts(s);
  }
  names_free(&v);
  return ok ? 0 : 1;
}
