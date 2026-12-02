/* A TLV (type, length, value) reader over a byte buffer, with a position the caller keeps. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct _View tlv { uint8_t type; uint16_t len; const uint8_t *__counted_by(len) value; };

/* The next record and *status 1; or an empty one and *status 0 at the end, -1 if it is cut short. */
static struct tlv tlv_next(const uint8_t *__counted_by(n) buf, size_t n, size_t *pos, int *status) {
  struct tlv t = {0, 0, buf};
  size_t at = *pos;
  *status = 0;
  if (at > n || n - at < 3)
    return t;
  uint16_t len = (uint16_t)((buf[at + 1] << 8) | buf[at + 2]);
  *status = -1;
  if (n - at - 3 < len)
    return t;
  t.type = buf[at];
  t.value = buf + at + 3;
  t.len = len;
  *pos = at + 3 + len;
  *status = 1;
  return t;
}

static uint32_t be32(const uint8_t *__counted_by(4) p) {
  return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | p[3];
}

int main(void) {
  static const uint8_t msg[] = {
      0x01, 0x00, 0x04, 0xDE, 0xAD, 0xBE, 0xEF, /* u32 */
      0x02, 0x00, 0x03, 'a',  'b',  'c',        /* text */
      0x03, 0x00, 0x00,                         /* flag */
  };
  size_t pos = 0;
  int r, count = 0;
  uint32_t id = 0;
  char name[8] = "";
  for (;;) {
    struct tlv t = tlv_next(msg, sizeof msg, &pos, &r);
    if (r != 1)
      break;
    count++;
    switch (t.type) {
    case 1:
      if (t.len == 4)
        id = be32(t.value);
      break;
    case 2:
      if (t.len < sizeof name) {
        memcpy(name, t.value, t.len);
        name[t.len] = '\0';
      }
      break;
    default:
      break;
    }
  }
  printf("count=%d id=%08X name=%s r=%d\n", count, id, name, r);
  if (r != 0 || count != 3 || id != 0xDEADBEEF || strcmp(name, "abc") != 0)
    return 1;
  pos = 0;
  (void)tlv_next(msg, 5, &pos, &r);
  return r == -1 ? 0 : 1;
}
