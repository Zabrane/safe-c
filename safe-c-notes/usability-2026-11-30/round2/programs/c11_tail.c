/* tail -n N: remember where the last N lines start, in a small ring. */
#include <stdio.h>
#include <string.h>

#define KEEP 3

static const char text[] = "l1\nl2\nl3\nl4\nl5\nl6\n";

int main(void) {
  size_t starts[KEEP];
  int count = 0;
  size_t at = 0, n = sizeof text - 1;
  while (at < n) {
    starts[count % KEEP] = at;
    count++;
    while (at < n && text[at] != '\n')
      at++;
    if (at < n)
      at++;
  }
  int first = count > KEEP ? count - KEEP : 0;
  char out[64] = "";
  for (int i = first; i < count; i++) {
    size_t s = starts[i % KEEP];
    size_t len = strcspn(text + s, "\n");
    fwrite(text + s, 1, len, stdout);
    putchar('\n');
    size_t used = strlen(out);
    if (used + len + 2 > sizeof out)
      return 1;
    memcpy(out + used, text + s, len);
    out[used + len] = '|';
    out[used + len + 1] = '\0';
  }
  return strcmp(out, "l4|l5|l6|") == 0 ? 0 : 1;
}
