/* Bitfields cannot be read either, even when only an initializer sets them. */
#include <stdio.h>
struct flags { unsigned ready : 1; unsigned mode : 3; unsigned count : 12; };
int main(void) {
  struct flags f = {1, 5, 100};
  printf("%u %u %u\n", f.ready, f.mode, f.count);
  return f.mode == 5 && f.count == 100 ? 0 : 1;
}
