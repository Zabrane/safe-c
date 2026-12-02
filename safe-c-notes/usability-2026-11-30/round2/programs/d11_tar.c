/* Read the fixed-width fields of a tar-style header: names, octal numbers, a checksum. */
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct tar_header {
  char name[20];
  char mode[8];
  char size[12];
  char chksum[8];
  char typeflag;
  char pad[15];
};

static long octal(const char *__counted_by(n) field, size_t n) {
  long v = 0;
  size_t i = 0;
  while (i < n && field[i] == ' ')
    i++;
  for (; i < n && field[i] >= '0' && field[i] <= '7'; i++)
    v = v * 8 + (field[i] - '0');
  return v;
}

static unsigned header_sum(const struct tar_header *h) {
  unsigned char p[sizeof *h];
  unsigned sum = 0;
  memcpy(p, h, sizeof p);
  for (size_t i = 0; i < sizeof *h; i++) {
    size_t off = offsetof(struct tar_header, chksum);
    sum += (i >= off && i < off + sizeof h->chksum) ? ' ' : p[i];
  }
  return sum;
}

static void header_make(struct tar_header *h, const char *name, unsigned mode, unsigned long size) {
  memset(h, 0, sizeof *h);
  strlcpy(h->name, name, sizeof h->name);
  snprintf(h->mode, sizeof h->mode, "%07o", mode);
  snprintf(h->size, sizeof h->size, "%011lo", size);
  h->typeflag = '0';
  snprintf(h->chksum, sizeof h->chksum, "%06o", header_sum(h));
}

int main(void) {
  struct tar_header h;
  uint8_t wire[sizeof h];
  header_make(&h, "notes/todo.txt", 0644, 1234);
  memcpy(wire, &h, sizeof h);

  struct tar_header in;
  memcpy(&in, wire, sizeof in);
  in.name[sizeof in.name - 1] = '\0';
  long mode = octal(in.mode, sizeof in.mode);
  long size = octal(in.size, sizeof in.size);
  long sum = octal(in.chksum, sizeof in.chksum);
  printf("%s mode=%lo size=%ld type=%c sum=%ld\n", in.name, mode, size, in.typeflag, sum);
  if (mode != 0644 || size != 1234 || strcmp(in.name, "notes/todo.txt") != 0)
    return 1;
  if ((unsigned)sum != header_sum(&in))
    return 1;
  in.size[3] = '7';
  return (unsigned)sum != header_sum(&in) ? 0 : 1;
}
