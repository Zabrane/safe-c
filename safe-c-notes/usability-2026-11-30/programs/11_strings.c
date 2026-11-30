/* String handling in a char buffer: format, reverse, uppercase. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

static void reverse(char *__counted_by(n) s, size_t n) {
  for (size_t i = 0; i < n / 2; i++) {
    char t = s[i];
    s[i] = s[n - 1 - i];
    s[n - 1 - i] = t;
  }
}

static void upper(char *__null_terminated s _Noescape) {
  for (; *s; s++)
    *s = (char)toupper((unsigned char)*s);
}

int main(void) {
  char buf[32];
  snprintf(buf, sizeof buf, "%s, %s!", "hello", "world");
  reverse(buf, strlen(buf));
  upper(buf);
  puts(buf);
  return strcmp(buf, "!DLROW ,OLLEH") == 0 ? 0 : 1;
}
