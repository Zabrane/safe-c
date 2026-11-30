/* An expression tree of owned nodes: parse "1 + 2 * (3 - 4)", evaluate, print, free. */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>

struct expr {
  char op; /* 0 for a number */
  long value;
  struct expr *_Owned _Nullable left, *_Owned _Nullable right;
};

static void expr_free(struct expr *_Owned _Nullable e) {
  if (!e)
    return;
  expr_free(_Take(e->left));
  expr_free(_Take(e->right));
  free(e);
}

static struct expr *_Owned _Nullable node(char op, long value, struct expr *_Owned _Nullable l, struct expr *_Owned _Nullable r) {
  struct expr *_Owned _Nullable e = calloc(1, sizeof *e);
  if (!e) {
    expr_free(l);
    expr_free(r);
    return NULL;
  }
  e->op = op;
  e->value = value;
  e->left = l;
  e->right = r;
  return e;
}

struct _View parser { const char *p; int failed; };

static void skip(struct parser *ps) {
  while (*ps->p == ' ')
    ps->p++;
}

static struct expr *_Owned _Nullable parse_sum(struct parser *ps);

static struct expr *_Owned _Nullable parse_atom(struct parser *ps) {
  skip(ps);
  if (*ps->p == '(') {
    ps->p++;
    struct expr *_Owned _Nullable e = parse_sum(ps);
    skip(ps);
    if (*ps->p != ')') {
      ps->failed = 1;
      return e;
    }
    ps->p++;
    return e;
  }
  if (!isdigit((unsigned char)*ps->p)) {
    ps->failed = 1;
    return NULL;
  }
  long v = 0;
  while (isdigit((unsigned char)*ps->p))
    v = v * 10 + (*ps->p++ - '0');
  return node(0, v, NULL, NULL);
}

static struct expr *_Owned _Nullable parse_product(struct parser *ps) {
  struct expr *_Owned _Nullable left = parse_atom(ps);
  for (;;) {
    skip(ps);
    char op = *ps->p;
    if (op != '*' && op != '/')
      return left;
    ps->p++;
    left = node(op, 0, left, parse_atom(ps));
  }
}

static struct expr *_Owned _Nullable parse_sum(struct parser *ps) {
  struct expr *_Owned _Nullable left = parse_product(ps);
  for (;;) {
    skip(ps);
    char op = *ps->p;
    if (op != '+' && op != '-')
      return left;
    ps->p++;
    left = node(op, 0, left, parse_product(ps));
  }
}

static long eval(const struct expr *_Nullable e) {
  if (!e)
    return 0;
  long l = eval(e->left), r = eval(e->right);
  switch (e->op) {
  case '+': return l + r;
  case '-': return l - r;
  case '*': return l * r;
  case '/': return r ? l / r : 0;
  default: return e->value;
  }
}

static void print(const struct expr *_Nullable e) {
  if (!e)
    return;
  if (!e->op) {
    printf("%ld", e->value);
    return;
  }
  printf("(");
  print(e->left);
  printf(" %c ", e->op);
  print(e->right);
  printf(")");
}

static int run(const char *text, long want) {
  struct parser ps = {text, 0};
  struct expr *_Owned _Nullable e = parse_sum(&ps);
  skip(&ps);
  int ok = !ps.failed && *ps.p == '\0' && e != NULL;
  long got = eval(e);
  print(e);
  printf(" = %ld\n", got);
  expr_free(e);
  return ok && got == want;
}

int main(void) {
  if (!run("1 + 2 * (3 - 4)", -1) || !run("(10 - 4) / 3 * 7", 14) || !run("42", 42))
    return 1;
  struct parser bad = {"1 + * 2", 0};
  struct expr *_Owned _Nullable e = parse_sum(&bad);
  int failed = bad.failed;
  expr_free(e);
  return failed ? 0 : 1;
}
