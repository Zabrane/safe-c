/* A pointer to a global struct: a function may write through it, the function
   that took the address may not. */
#include <stdio.h>
struct dev { unsigned status, data; };
__unsafe static struct dev device; /* one thread */
static void dev_reset(struct dev *d) { d->status = 1; }   /* accepted */
int main(void) {
  struct dev *d = &device;
  dev_reset(d);
  d->data = 7;                                             /* rejected */
  printf("%u %u\n", device.status, device.data);
  return 0;
}
