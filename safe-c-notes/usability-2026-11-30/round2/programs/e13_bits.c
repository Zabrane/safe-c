/* Bit packing: write fields of odd widths into a byte buffer MSB first, and read them back. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct bitbuf { uint8_t bytes[16]; size_t bitpos; };

static int put_bits(struct bitbuf *b, uint32_t value, unsigned width) {
  if (width > 32 || b->bitpos + width > sizeof b->bytes * 8)
    return 0;
  for (unsigned i = 0; i < width; i++) {
    unsigned bit = (value >> (width - 1 - i)) & 1u;
    size_t byte = b->bitpos / 8;
    unsigned shift = 7 - (unsigned)(b->bitpos % 8);
    b->bytes[byte] = (uint8_t)((b->bytes[byte] & ~(1u << shift)) | (bit << shift));
    b->bitpos++;
  }
  return 1;
}

static int get_bits(struct bitbuf *b, unsigned width, uint32_t *out) {
  uint32_t v = 0;
  if (width > 32 || b->bitpos + width > sizeof b->bytes * 8)
    return 0;
  for (unsigned i = 0; i < width; i++) {
    size_t byte = b->bitpos / 8;
    unsigned shift = 7 - (unsigned)(b->bitpos % 8);
    v = (v << 1) | ((b->bytes[byte] >> shift) & 1u);
    b->bitpos++;
  }
  *out = v;
  return 1;
}

int main(void) {
  static const struct { uint32_t value; unsigned width; } fields[] = {
      {5, 3}, {0, 1}, {1023, 10}, {0x1ABCD, 17}, {1, 1}, {0xFFFFFFFF, 32}, {42, 7},
  };
  size_t n = sizeof fields / sizeof fields[0];
  struct bitbuf b;
  memset(&b, 0, sizeof b);
  for (size_t i = 0; i < n; i++)
    if (!put_bits(&b, fields[i].value, fields[i].width))
      return 1;
  size_t total = b.bitpos;
  for (size_t i = 0; i < (total + 7) / 8; i++)
    printf("%02X", b.bytes[i]);
  printf(" (%zu bits)\n", total);
  b.bitpos = 0;
  for (size_t i = 0; i < n; i++) {
    uint32_t v;
    if (!get_bits(&b, fields[i].width, &v) || v != fields[i].value)
      return 1;
  }
  b.bitpos = 120;
  return put_bits(&b, 1, 9) == 0 ? 0 : 1;
}
