/* Build a string with text.h: join words with a separator, then check it.
   The words are an array of structs: an array of 'struct str' is not allowed. */
#include <stdio.h>
#include "text.h"

struct word {
  const char *_Static s;
};

static int join(struct text *out, const struct word *__counted_by(n) words, size_t n, struct str sep) {
  for (size_t i = 0; i < n; i++) {
    if (i && !text_add(out, sep.p, sep.len))
      return 0;
    size_t len = strlen(words[i].s);
    if (!text_add(out, __null_terminated_to_indexable(words[i].s), len))
      return 0;
  }
  return 1;
}

int main(void) {
  static const struct word words[] = {{"one"}, {"two"}, {"three"}};
  struct text t = {0};
  if (!join(&t, words, 3, STR(" - "))) {
    text_free(&t);
    return 1;
  }
  int ok = str_eq(text_str(&t), STR("one - two - three"));
  str_write(text_str(&t), "\n", stdout);
  text_free(&t);
  return ok ? 0 : 1;
}
