/* LEB128 varints as protobuf uses them, with zigzag for signed values. */
#include <stdint.h>
#include <stdio.h>

static size_t varint_put(uint64_t v, uint8_t *__counted_by(cap) out, size_t cap) {
  size_t n = 0;
  do {
    if (n == cap)
      return 0;
    uint8_t b = v & 0x7F;
    v >>= 7;
    out[n++] = (uint8_t)(b | (v ? 0x80 : 0));
  } while (v);
  return n;
}

static size_t varint_get(const uint8_t *__counted_by(n) in, size_t n, uint64_t *out) {
  uint64_t v = 0;
  for (size_t i = 0; i < n && i < 10; i++) {
    v |= (uint64_t)(in[i] & 0x7F) << (7 * i);
    if (!(in[i] & 0x80)) {
      *out = v;
      return i + 1;
    }
  }
  return 0;
}

static uint64_t zigzag(int64_t v) { return ((uint64_t)v << 1) ^ (uint64_t)(v >> 63); }
static int64_t unzigzag(uint64_t v) { return (int64_t)(v >> 1) ^ -(int64_t)(v & 1); }

int main(void) {
  static const int64_t values[] = {0, 1, -1, 63, -64, 64, 300, -12345, INT64_MAX, INT64_MIN};
  uint8_t buf[128];
  size_t used = 0;
  for (size_t i = 0; i < sizeof values / sizeof values[0]; i++) {
    size_t n = varint_put(zigzag(values[i]), buf + used, sizeof buf - used);
    if (!n)
      return 1;
    used += n;
  }
  printf("%zu bytes:", used);
  for (size_t i = 0; i < used; i++)
    printf(" %02x", buf[i]);
  printf("\n");
  size_t at = 0;
  for (size_t i = 0; i < sizeof values / sizeof values[0]; i++) {
    uint64_t raw;
    size_t n = varint_get(buf + at, used - at, &raw);
    if (!n || unzigzag(raw) != values[i])
      return 1;
    at += n;
  }
  uint64_t raw;
  uint8_t cut[2] = {0x80, 0x80};
  if (at != used || varint_get(cut, 2, &raw) != 0)
    return 1;
  uint8_t one[1];
  return varint_put(300, one, 1) == 0 ? 0 : 1;
}
