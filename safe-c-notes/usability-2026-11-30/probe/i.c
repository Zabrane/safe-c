#include <stdio.h>
#include <string.h>
/* Skips leading blanks: returns a pointer into the caller's buffer. */
static char *skip_blanks(char *__counted_by(n) s, size_t n) {
  size_t i = 0;
  while (i < n && s[i] == ' ')
    i++;
  return s + i;
}
int main(void) {
  char line[] = "   hello";
  char *p = skip_blanks(line, sizeof line);
  puts(p);
  return strcmp(p, "hello") == 0 ? 0 : 1;
}
