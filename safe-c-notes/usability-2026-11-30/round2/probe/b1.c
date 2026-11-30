/* Writing a bitfield. */
#include <stdio.h>
struct flags { unsigned ready : 1; unsigned mode : 3; unsigned count : 12; };
#ifdef PTR
static void set_mode(struct flags *f, unsigned m) { f->mode = m & 7u; }
#endif
int main(void) {
  struct flags f = {0, 0, 0};
  f.ready = 1;
  f.count = 100;
#ifdef PTR
  set_mode(&f, 5);
#else
  f.mode = 5;
#endif
  printf("%u %u %u\n", f.ready, f.mode, f.count);
  return f.mode == 5 && f.count == 100 ? 0 : 1;
}
