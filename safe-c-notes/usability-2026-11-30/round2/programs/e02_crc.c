/* CRC-32 (table driven, table built at start) and CRC-16/CCITT (bitwise). */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

__unsafe static uint32_t crc_table[256];

static void crc32_init(void) {
  for (uint32_t i = 0; i < 256; i++) {
    uint32_t c = i;
    for (int k = 0; k < 8; k++)
      c = (c & 1) ? 0xEDB88320u ^ (c >> 1) : c >> 1;
    crc_table[i] = c;
  }
}

static uint32_t crc32(const uint8_t *__counted_by(n) data, size_t n) {
  uint32_t c = 0xFFFFFFFFu;
  for (size_t i = 0; i < n; i++)
    c = crc_table[(c ^ data[i]) & 0xFF] ^ (c >> 8);
  return c ^ 0xFFFFFFFFu;
}

static uint16_t crc16_ccitt(const uint8_t *__counted_by(n) data, size_t n) {
  uint16_t crc = 0xFFFF;
  for (size_t i = 0; i < n; i++) {
    crc ^= (uint16_t)(data[i] << 8);
    for (int k = 0; k < 8; k++)
      crc = (crc & 0x8000) ? (uint16_t)((crc << 1) ^ 0x1021) : (uint16_t)(crc << 1);
  }
  return crc;
}

int main(void) {
  const char *msg = "123456789";
  crc32_init();
  uint32_t c32 = crc32((const uint8_t *)msg, strlen(msg));
  uint16_t c16 = crc16_ccitt((const uint8_t *)msg, strlen(msg));
  printf("%08X %04X\n", c32, c16);
  return c32 == 0xCBF43926u && c16 == 0x29B1 ? 0 : 1;
}
