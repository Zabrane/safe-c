/* Run-length encode and decode a byte string. */
#include <stdio.h>
#include <string.h>

static size_t rle_encode(const char *__counted_by(n) in, size_t n, unsigned char *__counted_by(cap) out, size_t cap) {
  size_t o = 0;
  for (size_t i = 0; i < n;) {
    size_t run = 1;
    while (i + run < n && in[i + run] == in[i] && run < 255)
      run++;
    if (o + 2 > cap)
      return 0;
    out[o++] = (unsigned char)run;
    out[o++] = (unsigned char)in[i];
    i += run;
  }
  return o;
}

static size_t rle_decode(const unsigned char *__counted_by(n) in, size_t n, char *__counted_by(cap) out, size_t cap) {
  size_t o = 0;
  for (size_t i = 0; i + 1 < n; i += 2) {
    if (o + in[i] > cap)
      return 0;
    memset(out + o, in[i + 1], in[i]);
    o += in[i];
  }
  return o;
}

int main(void) {
  const char text[] = "aaaabbbcccccccccd";
  unsigned char packed[32];
  char back[32];
  size_t len = sizeof text - 1;
  size_t p = rle_encode(text, len, packed, sizeof packed);
  size_t d = rle_decode(packed, p, back, sizeof back);
  printf("%zu %zu\n", p, d);
  return p == 8 && d == len && memcmp(text, back, len) == 0 ? 0 : 1;
}
