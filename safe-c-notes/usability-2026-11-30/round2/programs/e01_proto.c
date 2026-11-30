/* A framed byte protocol: SYNC, length, type, payload, checksum. Encode then decode. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define SYNC 0x7E
#define MAX_PAYLOAD 32

struct frame {
  uint8_t type;
  uint8_t len;
  uint8_t payload[MAX_PAYLOAD];
};

static uint8_t checksum(const uint8_t *__counted_by(n) p, size_t n) {
  uint8_t sum = 0;
  for (size_t i = 0; i < n; i++)
    sum = (uint8_t)(sum + p[i]);
  return (uint8_t)(~sum + 1);
}

/* Returns the bytes written, or 0 if out is too small. */
static size_t encode(const struct frame *f, uint8_t *__counted_by(cap) out, size_t cap) {
  size_t need = 4u + f->len;
  if (f->len > MAX_PAYLOAD || need > cap)
    return 0;
  out[0] = SYNC;
  out[1] = f->len;
  out[2] = f->type;
  memcpy(&out[3], f->payload, f->len);
  out[3 + f->len] = checksum(out + 1, 2u + f->len);
  return need;
}

enum decode_result { DEC_OK, DEC_SHORT, DEC_BAD_SYNC, DEC_BAD_LEN, DEC_BAD_SUM };

static enum decode_result decode(const uint8_t *__counted_by(n) in, size_t n, struct frame *f) {
  if (n < 4)
    return DEC_SHORT;
  if (in[0] != SYNC)
    return DEC_BAD_SYNC;
  uint8_t len = in[1];
  if (len > MAX_PAYLOAD)
    return DEC_BAD_LEN;
  if (n < 4u + len)
    return DEC_SHORT;
  if (checksum(in + 1, 2u + len) != in[3 + len])
    return DEC_BAD_SUM;
  f->len = len;
  f->type = in[2];
  memcpy(f->payload, in + 3, len);
  return DEC_OK;
}

int main(void) {
  struct frame tx = {.type = 0x21, .len = 5, .payload = {'h', 'e', 'l', 'l', 'o'}};
  uint8_t wire[64];
  size_t n = encode(&tx, wire, sizeof wire);
  if (n != 9)
    return 1;
  for (size_t i = 0; i < n; i++)
    printf("%02X ", wire[i]);
  printf("\n");
  struct frame rx;
  memset(&rx, 0, sizeof rx);
  if (decode(wire, n, &rx) != DEC_OK)
    return 1;
  if (rx.type != tx.type || rx.len != tx.len || memcmp(rx.payload, tx.payload, tx.len) != 0)
    return 1;
  if (decode(wire, n - 1, &rx) != DEC_SHORT)
    return 1;
  wire[4] ^= 0x01;
  if (decode(wire, n, &rx) != DEC_BAD_SUM)
    return 1;
  uint8_t tiny[4];
  return encode(&tx, tiny, sizeof tiny) == 0 ? 0 : 1;
}
