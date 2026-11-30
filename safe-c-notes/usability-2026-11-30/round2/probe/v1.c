/* "Read the next record": a cursor into a buffer, and a record that points into the same buffer. */
#include <stdint.h>
#include <stdio.h>
struct _View cursor { const uint8_t *__counted_by(left) p; size_t left; };
struct _View field { const uint8_t *__counted_by(len) bytes; size_t len; };
static int next_field(struct cursor *c, struct field *out) {
  if (c->left < 1 || c->left - 1 < c->p[0])
    return 0;
  size_t len = c->p[0];
  const uint8_t *at = c->p + 1;
  size_t rest = c->left - 1 - len;
  out->bytes = at;
  out->len = len;
  c->p = at + len;
  c->left = rest;
  return 1;
}
int main(void) {
  static const uint8_t msg[] = {2, 'h', 'i', 3, 'y', 'o', 'u'};
  struct cursor c = {msg, sizeof msg};
  struct field f = {msg, 0};
  int n = 0;
  while (next_field(&c, &f))
    n += (int)f.len;
  printf("%d\n", n);
  return n == 5 ? 0 : 1;
}
