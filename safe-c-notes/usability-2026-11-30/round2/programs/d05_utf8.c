/* UTF-8: decode code points, reject bad sequences, and encode back. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* Decodes one code point from s[0..n). Returns bytes used, or 0 if it is not valid UTF-8. */
static size_t utf8_decode(const unsigned char *__counted_by(n) s, size_t n, uint32_t *cp) {
  if (n == 0)
    return 0;
  unsigned char b = s[0];
  size_t len;
  uint32_t v, min;
  if (b < 0x80) { *cp = b; return 1; }
  else if ((b & 0xE0) == 0xC0) { len = 2; v = b & 0x1F; min = 0x80; }
  else if ((b & 0xF0) == 0xE0) { len = 3; v = b & 0x0F; min = 0x800; }
  else if ((b & 0xF8) == 0xF0) { len = 4; v = b & 0x07; min = 0x10000; }
  else return 0;
  if (n < len)
    return 0;
  for (size_t i = 1; i < len; i++) {
    if ((s[i] & 0xC0) != 0x80)
      return 0;
    v = (v << 6) | (s[i] & 0x3F);
  }
  if (v < min || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF))
    return 0;
  *cp = v;
  return len;
}

static size_t utf8_encode(uint32_t cp, unsigned char out[4]) {
  if (cp < 0x80) { out[0] = (unsigned char)cp; return 1; }
  if (cp < 0x800) { out[0] = (unsigned char)(0xC0 | (cp >> 6)); out[1] = (unsigned char)(0x80 | (cp & 0x3F)); return 2; }
  if (cp < 0x10000) {
    out[0] = (unsigned char)(0xE0 | (cp >> 12));
    out[1] = (unsigned char)(0x80 | ((cp >> 6) & 0x3F));
    out[2] = (unsigned char)(0x80 | (cp & 0x3F));
    return 3;
  }
  out[0] = (unsigned char)(0xF0 | (cp >> 18));
  out[1] = (unsigned char)(0x80 | ((cp >> 12) & 0x3F));
  out[2] = (unsigned char)(0x80 | ((cp >> 6) & 0x3F));
  out[3] = (unsigned char)(0x80 | (cp & 0x3F));
  return 4;
}

/* Number of code points, or -1 if s is not valid. */
static long utf8_count(const char *s _Noescape) {
  size_t n = strlen(s);
  const unsigned char *p = (const unsigned char *)__null_terminated_to_indexable(s);
  long count = 0;
  while (n > 0) {
    uint32_t cp;
    size_t used = utf8_decode(p, n, &cp);
    if (!used)
      return -1;
    p += used;
    n -= used;
    count++;
  }
  return count;
}

int main(void) {
  static const char text[] = "na\xC3\xAFve \xE2\x82\xAC" "5 \xF0\x9F\x98\x80";
  const unsigned char *p = (const unsigned char *)text;
  size_t n = sizeof text - 1;
  unsigned char back[32];
  size_t nb = 0;
  while (n > 0) {
    uint32_t cp;
    size_t used = utf8_decode(p, n, &cp);
    if (!used)
      return 1;
    printf("U+%04X ", cp);
    nb += utf8_encode(cp, back + nb);
    p += used;
    n -= used;
  }
  printf("\n");
  if (nb != sizeof text - 1 || memcmp(back, text, nb) != 0)
    return 1;
  if (utf8_count(text) != 10)
    return 1;
  /* overlong, surrogate, truncated, stray continuation */
  if (utf8_count("\xC0\x80") != -1 || utf8_count("\xED\xA0\x80") != -1 ||
      utf8_count("\xE2\x82") != -1 || utf8_count("a\x80") != -1)
    return 1;
  return 0;
}
