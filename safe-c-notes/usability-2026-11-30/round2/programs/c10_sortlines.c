/* sort: qsort an array of lines, with -r and -n style comparators. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* qsort hands the comparator 'const void *'; turning that back into a pointer
   to a string pointer is not checked, so this one function answers for it. */
_Trusted static const char *elem(const void *p) {
  const char *__null_terminated s;
  __unsafe { s = *(const char *__null_terminated const *__single)p; }
  return s;
}

static int by_text(const void *a, const void *b) {
  return strcmp(elem(a), elem(b));
}

static int by_number_desc(const void *a, const void *b) {
  long x = strtol(elem(a), NULL, 10);
  long y = strtol(elem(b), NULL, 10);
  return (x < y) - (x > y);
}

#define MAX_LINES 8
struct lines { size_t n; const char *_Static v[MAX_LINES]; };

/* Passing an array of pointers to qsort as 'void *' is not checked either. */
_Trusted static void sort_lines(struct lines *l, int (*cmp)(const void *, const void *)) {
  if (l->n > MAX_LINES)
    return;
  __unsafe { qsort(l->v, l->n, sizeof l->v[0], cmp); }
}

int main(void) {
  struct lines lines = {5, {"pear", "apple", "fig", "banana", "cherry"}};
  size_t n = lines.n;
  sort_lines(&lines, by_text);
  for (size_t i = 0; i < n; i++)
    puts(lines.v[i]);
  if (strcmp(lines.v[0], "apple") != 0 || strcmp(lines.v[4], "pear") != 0)
    return 1;

  struct lines nums = {4, {"10", "9", "200", "-3"}};
  sort_lines(&nums, by_number_desc);
  for (int i = 0; i < 4; i++)
    puts(nums.v[i]);
  return strcmp(nums.v[0], "200") == 0 && strcmp(nums.v[3], "-3") == 0 ? 0 : 1;
}
