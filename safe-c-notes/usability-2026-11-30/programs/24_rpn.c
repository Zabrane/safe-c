/* Reverse Polish calculator with a fixed stack. */
#include <stdio.h>
#include "text.h"

#define DEPTH 16
struct stack {
  long v[DEPTH];
  int n;
};

static int push(struct stack *s, long x) {
  if (s->n >= DEPTH)
    return 0;
  s->v[s->n++] = x;
  return 1;
}

static int pop(struct stack *s, long *x) {
  if (s->n <= 0)
    return 0;
  *x = s->v[--s->n];
  return 1;
}

static int rpn(struct str src, long *result) {
  struct stack s = {{0}, 0};
  for (struct str rest = str_trim(src); rest.len; rest = str_trim(str_after(rest, ' '))) {
    struct str tok = str_before(rest, ' ');
    long a, b, n;
    if (str_int(tok, &n) == STR_OK) {
      if (!push(&s, n))
        return 0;
      continue;
    }
    if (tok.len != 1 || !pop(&s, &b) || !pop(&s, &a))
      return 0;
    switch (tok.p[0]) {
    case '+': n = a + b; break;
    case '-': n = a - b; break;
    case '*': n = a * b; break;
    case '/':
      if (b == 0)
        return 0;
      n = a / b;
      break;
    default:
      return 0;
    }
    if (!push(&s, n))
      return 0;
  }
  return s.n == 1 && pop(&s, result);
}

int main(void) {
  long r = 0, bad = 0;
  int ok = rpn(STR("3 4 + 2 * 7 -"), &r);
  int fail = rpn(STR("1 +"), &bad);
  printf("%ld\n", r);
  return ok && r == 7 && !fail ? 0 : 1;
}
