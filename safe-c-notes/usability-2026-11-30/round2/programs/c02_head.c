/* head -n N over a fixed text, using strchr to find line ends. */
#include <stdio.h>
#include <string.h>

static const char text[] = "one\ntwo\nthree\nfour\nfive\n";

static int head(const char *s, int n, char *__counted_by(outsz) out, size_t outsz) {
  size_t used = 0;
  int printed = 0;
  while (printed < n && *s) {
    const char *nl = strchr(s, '\n');
    size_t len = nl ? (size_t)(nl - s) + 1 : strlen(s);
    if (used + len >= outsz)
      break;
    memcpy(out + used, __null_terminated_to_indexable(s), len);
    used += len;
    for (size_t k = 0; k < len; k++)
      s++;
    printed++;
  }
  out[used] = '\0';
  return printed;
}

int main(void) {
  char buf[64];
  int n = head(text, 3, buf, sizeof buf);
  fputs(buf, stdout);
  if (n != 3 || strcmp(buf, "one\ntwo\nthree\n") != 0)
    return 1;
  n = head(text, 10, buf, sizeof buf);
  return n == 5 ? 0 : 1;
}
