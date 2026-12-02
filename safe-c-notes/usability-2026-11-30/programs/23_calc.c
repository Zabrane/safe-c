/* Recursive-descent calculator: + - * / and parentheses over integers. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

struct _View parser {
  const char *__counted_by(len) src;
  size_t len;
  size_t pos;
  int error;
};

static char peek(struct parser *p) {
  while (p->pos < p->len && p->src[p->pos] == ' ')
    p->pos++;
  return p->pos < p->len ? p->src[p->pos] : '\0';
}

static long expr(struct parser *p);

static long primary(struct parser *p) {
  char c = peek(p);
  if (c == '(') {
    p->pos++;
    long v = expr(p);
    if (peek(p) == ')')
      p->pos++;
    else
      p->error = 1;
    return v;
  }
  if (c == '-') {
    p->pos++;
    return -primary(p);
  }
  if (!isdigit((unsigned char)c)) {
    p->error = 1;
    return 0;
  }
  long v = 0;
  while (p->pos < p->len && isdigit((unsigned char)p->src[p->pos]))
    v = v * 10 + (p->src[p->pos++] - '0');
  return v;
}

static long term(struct parser *p) {
  long v = primary(p);
  for (;;) {
    char c = peek(p);
    if (c == '*') {
      p->pos++;
      v *= primary(p);
    } else if (c == '/') {
      p->pos++;
      long d = primary(p);
      if (d == 0) {
        p->error = 1;
        return 0;
      }
      v /= d;
    } else {
      return v;
    }
  }
}

static long expr(struct parser *p) {
  long v = term(p);
  for (;;) {
    char c = peek(p);
    if (c == '+') {
      p->pos++;
      v += term(p);
    } else if (c == '-') {
      p->pos++;
      v -= term(p);
    } else {
      return v;
    }
  }
}

static int eval(const char *text, long *out) {
  size_t n = strlen(text);
  struct parser p = {__null_terminated_to_indexable(text), n, 0, 0};
  *out = expr(&p);
  return !p.error && peek(&p) == '\0';
}

int main(void) {
  long a = 0, b = 0, c = 0;
  int ok = eval("1 + 2 * 3", &a) && eval("(1 + 2) * -3 + 20 / 4", &b);
  int bad = eval("2 * (3 + ", &c);
  printf("%ld %ld %d\n", a, b, bad);
  return ok && a == 7 && b == -4 && !bad ? 0 : 1;
}
