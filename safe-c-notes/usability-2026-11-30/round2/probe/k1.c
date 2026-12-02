/* The fix-it for an unannotated buffer names the wrong parameter as its length. */
#include <stdio.h>
static void fill(const char *__counted_by(len) src, size_t len, char *out, size_t outsz) {
  size_t n = len < outsz - 1 ? len : outsz - 1;
  for (size_t i = 0; i < n; i++)
    out[i] = src[i];          /* note: declare its length with '__counted_by(len)': it is outsz */
  out[n] = '\0';
}
int main(void) {
  char buf[4];
  fill("abcdefgh", 8, buf, sizeof buf);
  puts(buf);
  return 0;
}
