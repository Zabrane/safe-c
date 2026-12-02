/* cut -d: -f N over passwd-style lines. */
#include <stdio.h>
#include <string.h>

static const char data[] =
    "root:x:0:0:System Administrator:/var/root:/bin/sh\n"
    "daemon:x:1:1:System Services:/var/root:/usr/bin/false\n"
    "nobody:x:-2:-2:Unprivileged User:/var/empty:/usr/bin/false\n";

/* Copies field number 'want' (from 1) of line[0..len) into out. */
static int cut_field(const char *__counted_by(len) line, size_t len, char delim, int want,
                     char *__counted_by(outsz) out, size_t outsz) {
  int field = 1;
  size_t start = 0;
  for (size_t i = 0; i <= len; i++) {
    if (i == len || line[i] == delim) {
      if (field == want) {
        size_t n = i - start;
        if (n >= outsz)
          n = outsz - 1;
        memcpy(out, line + start, n);
        out[n] = '\0';
        return 1;
      }
      field++;
      start = i + 1;
    }
  }
  return 0;
}

int main(void) {
  char field[64];
  const char *p = data;
  int ok = 0;
  while (*p) {
    size_t len = strcspn(p, "\n");
    if (cut_field(p, len, ':', 5, field, sizeof field)) {
      puts(field);
      ok++;
    }
    p += len;
    if (*p == '\n')
      p++;
  }
  if (cut_field("a:b", 3, ':', 3, field, sizeof field))
    return 1;
  return ok == 3 ? 0 : 1;
}
