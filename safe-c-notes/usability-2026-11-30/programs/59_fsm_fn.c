/* A state machine whose states are functions: a comment stripper for C-like text. */
#include <stdio.h>
#include <string.h>

enum state { CODE, SLASH, COMMENT, STAR, N_STATES };

struct out {
  char buf[64];
  size_t n;
};

static void emit(struct out *o, char c) {
  if (o->n + 1 < sizeof o->buf)
    o->buf[o->n++] = c;
}

typedef enum state (*state_fn)(struct out *o, char c);

static enum state in_code(struct out *o, char c) {
  if (c == '/')
    return SLASH;
  emit(o, c);
  return CODE;
}
static enum state in_slash(struct out *o, char c) {
  if (c == '*')
    return COMMENT;
  emit(o, '/');
  emit(o, c);
  return CODE;
}
static enum state in_comment(struct out *o, char c) {
  (void)o;
  return c == '*' ? STAR : COMMENT;
}
static enum state in_star(struct out *o, char c) {
  (void)o;
  return c == '/' ? CODE : c == '*' ? STAR : COMMENT;
}

struct handler {
  state_fn fn;
};
static const struct handler handlers[N_STATES] = {{in_code}, {in_slash}, {in_comment}, {in_star}};

int main(void) {
  const char src[] = "a = b / c; /* divide **/ x = 1; /* more */ y";
  struct out o = {"", 0};
  enum state s = CODE;
  for (size_t i = 0; i < sizeof src - 1; i++)
    s = handlers[s].fn(&o, src[i]);
  o.buf[o.n] = '\0';
  puts(o.buf);
  return s == CODE && strcmp(o.buf, "a = b / c;  x = 1;  y") == 0 ? 0 : 1;
}
