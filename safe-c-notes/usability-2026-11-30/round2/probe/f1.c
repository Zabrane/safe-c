/* A callback that takes text.h's struct str. */
#include "text.h"
typedef int (*visit_fn)(struct str word);
static int count_long(struct str word) { return word.len > 3; }
static int each_word(struct str s, visit_fn visit) {
  int total = 0;
  for (struct str rest = s; rest.len; rest = str_after(rest, ' '))
    total += visit(str_before(rest, ' '));
  return total;
}
int main(void) { return each_word(STR("a quick brown fox"), count_long) == 2 ? 0 : 1; }
