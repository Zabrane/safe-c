/* Count words in a sentence with map.h. */
#include <stdio.h>
#define MAP_NAME counts
#define MAP_VALUE int
#include "map.h"

int main(void) {
  struct str text = STR("the quick brown fox jumps over the lazy dog the end");
  struct counts m = {0};
  for (struct str rest = text; rest.len; rest = str_after(rest, ' ')) {
    struct str word = str_before(rest, ' ');
    int *_Nullable n = counts_get(&m, word);
    if (n)
      (*n)++;
    else if (!counts_put(&m, word, 1)) {
      counts_free(&m);
      return 1;
    }
  }
  int *_Nullable the = counts_get(&m, STR("the"));
  int a = the ? *the : 0;
  int *_Nullable fox = counts_get(&m, STR("fox"));
  int b = fox ? *fox : 0;
  size_t distinct = m.len;
  counts_free(&m);
  printf("the=%d fox=%d distinct=%zu\n", a, b, distinct);
  return a == 3 && b == 1 && distinct == 9 ? 0 : 1;
}
