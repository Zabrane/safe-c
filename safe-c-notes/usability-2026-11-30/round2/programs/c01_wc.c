/* wc over a fixed text: lines, words, bytes, longest line. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

static const char text[] =
    "the quick brown fox\n"
    "jumps over\n"
    "\n"
    "the lazy dog  and more\n"
    "last line without newline";

struct counts { long lines, words, bytes, longest; };

static struct counts count(const char *s) {
  struct counts c = {0, 0, 0, 0};
  int in_word = 0;
  long cur = 0;
  for (const char *p = s; *p; p++) {
    c.bytes++;
    if (*p == '\n') {
      c.lines++;
      if (cur > c.longest) c.longest = cur;
      cur = 0;
    } else {
      cur++;
    }
    if (isspace((unsigned char)*p)) {
      in_word = 0;
    } else if (!in_word) {
      in_word = 1;
      c.words++;
    }
  }
  if (cur > c.longest) c.longest = cur;
  return c;
}

int main(void) {
  struct counts c = count(text);
  printf("%ld %ld %ld %ld\n", c.lines, c.words, c.bytes, c.longest);
  if (c.lines != 4 || c.words != 15 || c.bytes != (long)strlen(text))
    return 1;
  return 0;
}
