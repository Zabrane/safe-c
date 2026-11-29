// text.h: struct str looks at text someone else owns (pointer + length),
// struct text owns text and grows. Every access is bounds checked.
#include "text.h"

int main(void) {
  struct str csv = STR(" 10, 20 ,x, -3 ");
  long total = 0;
  for (struct str rest = csv; rest.len; rest = str_after(rest, ',')) {
    long n;
    if (str_int(str_trim(str_before(rest, ',')), &n) == STR_OK)  // "x" is skipped
      total += n;
  }

  struct text t = {0};
  if (!text_add(&t, "hello", 5)) { text_free(&t); return 1; }
  int same = str_eq(text_str(&t), STR("hello"));
  text_free(&t);  // try deleting this line: a leak is an error
  return same && total == 27 ? 0 : 1;
}
