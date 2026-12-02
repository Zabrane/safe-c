/* hexdump -C: offset, sixteen bytes in hex, and the printable characters. */
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static void hex_line(char *__counted_by(cap) out, size_t cap, size_t offset,
                     const uint8_t *__counted_by(n) p, size_t n) {
  static const char digits[] = "0123456789abcdef";
  char ascii[17];
  size_t w = (size_t)snprintf(out, cap, "%08zx  ", offset);
  for (size_t i = 0; i < 16; i++) {
    if (w + 4 >= cap)
      break;
    if (i < n) {
      out[w++] = digits[p[i] >> 4];
      out[w++] = digits[p[i] & 15];
      ascii[i] = isprint(p[i]) ? (char)p[i] : '.';
    } else {
      out[w++] = ' ';
      out[w++] = ' ';
      ascii[i] = ' ';
    }
    out[w++] = ' ';
    if (i == 7)
      out[w++] = ' ';
  }
  size_t shown = n < 16 ? n : 16;
  if (w + shown + 4 > cap)
    return;
  out[w++] = ' ';
  out[w++] = '|';
  memcpy(out + w, ascii, shown);
  w += shown;
  out[w++] = '|';
  out[w] = '\0';
}

static void hexdump(const uint8_t *__counted_by(n) p, size_t n) {
  char line[96];
  for (size_t off = 0; off < n; off += 16) {
    size_t chunk = n - off < 16 ? n - off : 16;
    hex_line(line, sizeof line, off, p + off, chunk);
    puts(line);
  }
}

static int contains(const char *hay _Noescape, const char *needle) {
  return strstr(hay, needle) != NULL;
}

int main(void) {
  const char msg[] = "Hello, hexdump!\n\x01\x02\xff tail";
  hexdump((const uint8_t *)msg, sizeof msg);
  char line[96];
  hex_line(line, sizeof line, 0x10, (const uint8_t *)"AB", 2);
  return memcmp(line, "00000010  41 42 ", 16) == 0 && contains(line, "|AB|") ? 0 : 1;
}
