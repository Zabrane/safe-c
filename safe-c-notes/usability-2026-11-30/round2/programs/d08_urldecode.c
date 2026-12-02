/* Percent-decoding and encoding of URL query strings, and splitting key=value&key=value. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

static int hexval(int c) {
  if (c >= '0' && c <= '9') return c - '0';
  c = tolower(c);
  if (c >= 'a' && c <= 'f') return c - 'a' + 10;
  return -1;
}

/* Decodes src[0..n) into dst; returns -1 on a bad escape or if it does not fit. */
static int url_decode(const char *__counted_by(n) src, size_t n, char *__counted_by(cap) dst, size_t cap) {
  size_t w = 0;
  for (size_t i = 0; i < n; i++) {
    int c = (unsigned char)src[i];
    if (c == '+') {
      c = ' ';
    } else if (c == '%') {
      if (i + 2 >= n)
        return -1;
      int hi = hexval(src[i + 1]), lo = hexval(src[i + 2]);
      if (hi < 0 || lo < 0)
        return -1;
      c = hi * 16 + lo;
      i += 2;
    }
    if (w + 1 >= cap)
      return -1;
    dst[w++] = (char)c;
  }
  dst[w] = '\0';
  return (int)w;
}

static int url_encode(const char *src, char *__counted_by(cap) dst, size_t cap) {
  static const char hex[] = "0123456789ABCDEF";
  size_t w = 0;
  for (; *src; src++) {
    unsigned char c = (unsigned char)*src;
    if (isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') {
      if (w + 1 >= cap)
        return -1;
      dst[w++] = (char)c;
    } else {
      if (w + 3 >= cap)
        return -1;
      dst[w++] = '%';
      dst[w++] = hex[c >> 4];
      dst[w++] = hex[c & 15];
    }
  }
  dst[w] = '\0';
  return (int)w;
}

int main(void) {
  static const char query[] = "q=hello+world&lang=en%2DUS&note=50%25+off%21";
  char key[32], value[64], all[128] = "";
  size_t n = sizeof query - 1, start = 0;
  int pairs = 0;
  for (size_t i = 0; i <= n; i++) {
    if (i == n || query[i] == '&') {
      size_t eq = start;
      while (eq < i && query[eq] != '=')
        eq++;
      if (eq == i)
        return 1;
      if (url_decode(query + start, eq - start, key, sizeof key) < 0 ||
          url_decode(query + eq + 1, i - eq - 1, value, sizeof value) < 0)
        return 1;
      printf("%s = '%s'\n", key, value);
      strlcat(all, value, sizeof all);
      strlcat(all, ";", sizeof all);
      pairs++;
      start = i + 1;
    }
  }
  if (pairs != 3 || strcmp(all, "hello world;en-US;50% off!;") != 0)
    return 1;
  char enc[64];
  if (url_encode("50% off!", enc, sizeof enc) < 0 || strcmp(enc, "50%25%20off%21") != 0)
    return 1;
  return url_decode("%4", 2, value, sizeof value) == -1 && url_decode("%zz", 3, value, sizeof value) == -1 ? 0 : 1;
}
