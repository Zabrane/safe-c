/* Pack a sensor record into a little-endian wire format and back, field by field. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct reading { uint32_t stamp; int16_t temp_centi; uint16_t humidity; uint8_t flags; };
#define WIRE_SIZE 9

static void put_le16(uint8_t *__counted_by(2) p, uint16_t v) { p[0] = (uint8_t)v; p[1] = (uint8_t)(v >> 8); }
static void put_le32(uint8_t *__counted_by(4) p, uint32_t v) { put_le16(p, (uint16_t)v); put_le16(p + 2, (uint16_t)(v >> 16)); }
static uint16_t get_le16(const uint8_t *__counted_by(2) p) { return (uint16_t)(p[0] | (p[1] << 8)); }
static uint32_t get_le32(const uint8_t *__counted_by(4) p) { return get_le16(p) | ((uint32_t)get_le16(p + 2) << 16); }

static void pack(const struct reading *r, uint8_t out[WIRE_SIZE]) {
  put_le32(out, r->stamp);
  put_le16(out + 4, (uint16_t)r->temp_centi);
  put_le16(out + 6, r->humidity);
  out[8] = r->flags;
}

static void unpack(const uint8_t in[WIRE_SIZE], struct reading *r) {
  r->stamp = get_le32(in);
  r->temp_centi = (int16_t)get_le16(in + 4);
  r->humidity = get_le16(in + 6);
  r->flags = in[8];
}

int main(void) {
  struct reading a = {0x12345678u, -1250, 4711, 0x81}, b;
  uint8_t wire[WIRE_SIZE];
  pack(&a, wire);
  for (int i = 0; i < WIRE_SIZE; i++)
    printf("%02X", wire[i]);
  printf("\n");
  static const uint8_t want[WIRE_SIZE] = {0x78, 0x56, 0x34, 0x12, 0x1E, 0xFB, 0x67, 0x12, 0x81};
  if (memcmp(wire, want, WIRE_SIZE) != 0)
    return 1;
  unpack(wire, &b);
  return b.stamp == a.stamp && b.temp_centi == a.temp_centi && b.humidity == a.humidity && b.flags == a.flags ? 0 : 1;
}
