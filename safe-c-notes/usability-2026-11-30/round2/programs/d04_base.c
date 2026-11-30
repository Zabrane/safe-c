/* Number to text in any base 2..36, and back, with overflow checks. */
#include <limits.h>
#include <stdio.h>
#include <string.h>

/* Writes value in the base into buf; returns its length, or -1 if it does not fit. */
static int to_base(unsigned long value, int base, char *__counted_by(n) buf, size_t n) {
  char tmp[65];
  size_t len = 0;
  if (base < 2 || base > 36)
    return -1;
  do {
    int d = (int)(value % (unsigned long)base);
    tmp[len++] = (char)(d < 10 ? '0' + d : 'a' + d - 10);
    value /= (unsigned long)base;
  } while (value);
  if (len + 1 > n)
    return -1;
  for (size_t i = 0; i < len; i++)
    buf[i] = tmp[len - 1 - i];
  buf[len] = '\0';
  return (int)len;
}

static int digit_value(char c) {
  if (c >= '0' && c <= '9') return c - '0';
  if (c >= 'a' && c <= 'z') return c - 'a' + 10;
  if (c >= 'A' && c <= 'Z') return c - 'A' + 10;
  return -1;
}

static int from_base(const char *s _Noescape, int base, unsigned long *out) {
  unsigned long v = 0;
  if (!*s)
    return 0;
  for (; *s; s++) {
    int d = digit_value(*s);
    if (d < 0 || d >= base)
      return 0;
    if (v > (ULONG_MAX - (unsigned long)d) / (unsigned long)base)
      return 0;
    v = v * (unsigned long)base + (unsigned long)d;
  }
  *out = v;
  return 1;
}

int main(void) {
  char buf[65];
  static const int bases[] = {2, 8, 10, 16, 36};
  unsigned long v = 3735928559ul, back;
  for (size_t i = 0; i < sizeof bases / sizeof bases[0]; i++) {
    if (to_base(v, bases[i], buf, sizeof buf) < 0)
      return 1;
    printf("base %2d: %s\n", bases[i], buf);
    if (!from_base(buf, bases[i], &back) || back != v)
      return 1;
  }
  if (to_base(255, 16, buf, sizeof buf) != 2 || strcmp(buf, "ff") != 0)
    return 1;
  char small[4];
  if (to_base(4096, 10, small, sizeof small) != -1)
    return 1;
  if (from_base("12x", 10, &back) || from_base("ffffffffffffffffff", 16, &back))
    return 1;
  return 0;
}
