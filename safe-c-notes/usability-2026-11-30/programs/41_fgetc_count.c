/* wc by hand: count lines, words and bytes of a file with fgetc. */
#include <ctype.h>
#include <stdio.h>

struct counts {
  long lines, words, bytes;
};

static struct counts count(FILE *f) {
  struct counts c = {0, 0, 0};
  int ch, in_word = 0;
  while ((ch = fgetc(f)) != EOF) {
    c.bytes++;
    if (ch == '\n')
      c.lines++;
    if (isspace(ch)) {
      in_word = 0;
    } else if (!in_word) {
      in_word = 1;
      c.words++;
    }
  }
  return c;
}

int main(void) {
  const char *path = "usability_41.tmp";
  FILE *_Owned _Nullable f = fopen(path, "w");
  if (!f)
    return 1;
  fputs("the quick brown fox\njumps over\n\nthe lazy dog\n", f);
  fclose(f);
  f = fopen(path, "r");
  if (!f)
    return 1;
  struct counts c = count(f);
  fclose(f);
  remove(path);
  printf("%ld %ld %ld\n", c.lines, c.words, c.bytes);
  return c.lines == 4 && c.words == 9 && c.bytes == 45 ? 0 : 1;
}
