/* Number formatting by hand: decimal and hex into a caller's buffer. */
#include <stdio.h>
#include <string.h>

/* Writes v in the given base, with a terminator; returns the length or 0 if it does not fit. */
static size_t format(long v, int base, char *__counted_by(cap) out, size_t cap) {
  static const char digits[] = "0123456789abcdef";
  char tmp[70];
  size_t n = 0;
  unsigned long u = v < 0 ? 0ul - (unsigned long)v : (unsigned long)v;
  do {
    tmp[n++] = digits[u % (unsigned)base];
    u /= (unsigned)base;
  } while (u);
  if (v < 0)
    tmp[n++] = '-';
  if (n + 1 > cap)
    return 0;
  for (size_t i = 0; i < n; i++)
    out[i] = tmp[n - 1 - i];
  out[n] = '\0';
  return n;
}

int main(void) {
  char a[32], b[32], c[4];
  size_t la = format(-12345, 10, a, sizeof a);
  size_t lb = format(48879, 16, b, sizeof b);
  size_t lc = format(123456, 10, c, sizeof c);
  printf("%s %s %zu\n", a, b, lc);
  return la == 6 && strcmp(a, "-12345") == 0 && lb == 4 && strcmp(b, "beef") == 0 && lc == 0 ? 0 : 1;
}
