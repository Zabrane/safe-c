/* Decode a binary header from bytes: little-endian integers and a float. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct header {
  uint16_t version;
  uint32_t length;
  float scale;
};

static uint16_t get_u16(const unsigned char *__counted_by(2) p) {
  return (uint16_t)(p[0] | p[1] << 8);
}

static uint32_t get_u32(const unsigned char *__counted_by(4) p) {
  return (uint32_t)p[0] | (uint32_t)p[1] << 8 | (uint32_t)p[2] << 16 | (uint32_t)p[3] << 24;
}

static int decode(const unsigned char *__counted_by(n) buf, size_t n, struct header *h) {
  if (n < 10)
    return 0;
  h->version = get_u16(buf);
  h->length = get_u32(buf + 2);
  uint32_t bits = get_u32(buf + 6);
  memcpy(&h->scale, &bits, sizeof h->scale);
  return 1;
}

int main(void) {
  unsigned char wire[] = {0x02, 0x01, 0x78, 0x56, 0x34, 0x12, 0x00, 0x00, 0x20, 0x40};
  struct header h = {0};
  int ok = decode(wire, sizeof wire, &h);
  int short_ok = decode(wire, 5, &h);
  printf("%u %x %g\n", (unsigned)h.version, (unsigned)h.length, (double)h.scale);
  return ok && !short_ok && h.version == 258 && h.length == 0x12345678 && h.scale == 2.5f ? 0 : 1;
}
