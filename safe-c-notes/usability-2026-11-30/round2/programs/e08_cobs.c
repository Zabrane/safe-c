/* COBS: byte stuffing that removes zeros from a packet. Encode, decode, compare. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* Returns the encoded length; out needs n + n/254 + 1 bytes. */
static size_t cobs_encode(const uint8_t *__counted_by(n) in, size_t n,
                          uint8_t *__counted_by(cap) out, size_t cap) {
  size_t code_at = 0, w = 1;
  uint8_t code = 1;
  if (cap < n + n / 254 + 1)
    return 0;
  for (size_t r = 0; r < n; r++) {
    if (in[r] == 0) {
      out[code_at] = code;
      code_at = w++;
      code = 1;
    } else {
      out[w++] = in[r];
      code++;
      if (code == 0xFF) {
        out[code_at] = code;
        code_at = w++;
        code = 1;
      }
    }
  }
  out[code_at] = code;
  return w;
}

/* Returns the decoded length, or 0 for a bad packet. */
static size_t cobs_decode(const uint8_t *__counted_by(n) in, size_t n,
                          uint8_t *__counted_by(cap) out, size_t cap) {
  size_t r = 0, w = 0;
  while (r < n) {
    uint8_t code = in[r++];
    if (code == 0 || r + code - 1 > n)
      return 0;
    for (uint8_t i = 1; i < code; i++) {
      if (w == cap)
        return 0;
      out[w++] = in[r++];
    }
    if (code != 0xFF && r < n) {
      if (w == cap)
        return 0;
      out[w++] = 0;
    }
  }
  return w;
}

int main(void) {
  const uint8_t packet[] = {0x11, 0x22, 0x00, 0x33, 0x00, 0x00, 0x44};
  uint8_t enc[16], dec[16];
  size_t ne = cobs_encode(packet, sizeof packet, enc, sizeof enc);
  for (size_t i = 0; i < ne; i++) {
    printf("%02X ", enc[i]);
    if (enc[i] == 0)
      return 1;
  }
  printf("\n");
  size_t nd = cobs_decode(enc, ne, dec, sizeof dec);
  if (nd != sizeof packet || memcmp(dec, packet, nd) != 0)
    return 1;
  enc[0] = 0;
  return cobs_decode(enc, ne, dec, sizeof dec) == 0 ? 0 : 1;
}
