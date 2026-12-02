/* tr: translate characters through a 256-entry table built from two sets. */
#include <stdio.h>
#include <string.h>

static void build_table(unsigned char table[256], const char *from, const char *to) {
  for (int i = 0; i < 256; i++)
    table[i] = (unsigned char)i;
  char last = *to;
  for (; *from; from++) {
    /* a short 'to' repeats its last character, as tr does */
    if (*to) {
      last = *to;
      to++;
    }
    table[(unsigned char)*from] = (unsigned char)last;
  }
}

static void translate(char *__null_terminated s _Noescape, const unsigned char table[256]) {
  for (; *s; s++)
    *s = (char)table[(unsigned char)*s];
}

int main(void) {
  unsigned char table[256];
  char line[] = "Hello, World: a-b-c";
  build_table(table, "lo-:", "01_");
  translate(line, table);
  puts(line);
  return strcmp(line, "He001, W1r0d_ a_b_c") == 0 ? 0 : 1;
}
