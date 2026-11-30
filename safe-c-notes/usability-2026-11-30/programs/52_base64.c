/* Base64 encoding into a caller's buffer. */
#include <stdio.h>
#include <string.h>

static const char alphabet[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

/* Returns the encoded length, or 0 if out is too small. */
static size_t base64(const unsigned char *__counted_by(n) in, size_t n, char *__counted_by(cap) out, size_t cap) {
  size_t need = (n + 2) / 3 * 4;
  if (need + 1 > cap)
    return 0;
  size_t o = 0;
  for (size_t i = 0; i < n; i += 3) {
    unsigned v = (unsigned)in[i] << 16;
    if (i + 1 < n)
      v |= (unsigned)in[i + 1] << 8;
    if (i + 2 < n)
      v |= in[i + 2];
    out[o++] = alphabet[v >> 18 & 63];
    out[o++] = alphabet[v >> 12 & 63];
    out[o++] = i + 1 < n ? alphabet[v >> 6 & 63] : '=';
    out[o++] = i + 2 < n ? alphabet[v & 63] : '=';
  }
  out[o] = '\0';
  return o;
}

int main(void) {
  const char *msg = "Many hands make light work.";
  char out[64], small[8];
  size_t n = base64((const unsigned char *)msg, strlen(msg), out, sizeof out);
  size_t m = base64((const unsigned char *)"ab", 2, small, sizeof small);
  size_t z = base64((const unsigned char *)msg, strlen(msg), small, sizeof small);
  printf("%s %s\n", out, small);
  return n == 36 && strcmp(out, "TWFueSBoYW5kcyBtYWtlIGxpZ2h0IHdvcmsu") == 0 && m == 4 &&
         strcmp(small, "YWI=") == 0 && z == 0 ? 0 : 1;
}
