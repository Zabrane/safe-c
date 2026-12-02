/* Button debouncing over a recorded sample trace, with an event callback. */
#include <stdint.h>
#include <stdio.h>

struct button {
  uint8_t history; /* last 8 samples, newest in bit 0 */
  uint8_t pressed;
  void (*on_change)(int pressed, void *_Unchecked user);
  void *_Unchecked user;
};

static void button_sample(struct button *b, int raw) {
  b->history = (uint8_t)((b->history << 1) | (raw & 1));
  uint8_t last4 = b->history & 0x0F;
  if (!b->pressed && last4 == 0x0F) {
    b->pressed = 1;
    if (b->on_change)
      b->on_change(1, b->user);
  } else if (b->pressed && last4 == 0x00) {
    b->pressed = 0;
    if (b->on_change)
      b->on_change(0, b->user);
  }
}

struct counts { int presses, releases; };

_Trusted static void count_change(int pressed, void *_Unchecked user) {
  struct counts *__single c;
  __unsafe { c = user; }
  if (pressed)
    c->presses++;
  else
    c->releases++;
}

int main(void) {
  /* bouncy press, hold, bouncy release, glitch, clean press */
  static const char trace[] = "0010110111111110100100000000100000111110000";
  struct counts c = {0, 0};
  struct button b = {0, 0, count_change, &c};
  for (const char *p = trace; *p; p++)
    button_sample(&b, *p - '0');
  printf("presses=%d releases=%d\n", c.presses, c.releases);
  return c.presses == 2 && c.releases == 2 ? 0 : 1;
}
