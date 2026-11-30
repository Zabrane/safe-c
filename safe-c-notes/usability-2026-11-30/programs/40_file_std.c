/* file.h: write a file whole, read it back, count its lines. */
#include <stdio.h>
#include "file.h"

int main(void) {
  const char *__null_terminated path = "usability_40.tmp";
  struct text out = {0}, in = {0};
  for (int i = 0; i < 100; i++) {
    char line[32];
    int n = snprintf(line, sizeof line, "line %d\n", i);
    if (n < 0 || (size_t)n >= sizeof line || !text_add(&out, line, (size_t)n)) {
      text_free(&out);
      return 1;
    }
  }
  int err = file_write(path, text_str(&out));
  if (!err)
    err = file_read(path, &in);
  remove(path);
  int lines = 0;
  for (struct str rest = text_str(&in); rest.len; rest = str_after(rest, '\n'))
    lines++;
  int same = str_eq(text_str(&in), text_str(&out));
  text_free(&out);
  text_free(&in);
  printf("%d %d\n", lines, same);
  return !err && lines == 100 && same ? 0 : 1;
}
