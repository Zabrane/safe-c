/* A tokenizer for arithmetic: numbers, identifiers, operators. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

enum kind { T_NUM, T_IDENT, T_OP, T_END };

struct token {
  enum kind kind;
  size_t start, len;
};

struct _View lexer {
  const char *__counted_by(len) src;
  size_t len;
  size_t pos;
};

static struct token next(struct lexer *lx) {
  while (lx->pos < lx->len && isspace((unsigned char)lx->src[lx->pos]))
    lx->pos++;
  struct token t = {T_END, lx->pos, 0};
  if (lx->pos >= lx->len)
    return t;
  char c = lx->src[lx->pos];
  if (isdigit((unsigned char)c)) {
    t.kind = T_NUM;
    while (lx->pos < lx->len && isdigit((unsigned char)lx->src[lx->pos]))
      lx->pos++;
  } else if (isalpha((unsigned char)c) || c == '_') {
    t.kind = T_IDENT;
    while (lx->pos < lx->len && (isalnum((unsigned char)lx->src[lx->pos]) || lx->src[lx->pos] == '_'))
      lx->pos++;
  } else {
    t.kind = T_OP;
    lx->pos++;
  }
  t.len = lx->pos - t.start;
  return t;
}

int main(void) {
  const char *text = "x1 = 42 + foo_bar * (7 - y)";
  size_t n = strlen(text);
  struct lexer lx = {text, n, 0};
  int counts[4] = {0};
  for (;;) {
    struct token t = next(&lx);
    counts[t.kind]++;
    if (t.kind == T_END)
      break;
    printf("%d:", (int)t.kind);
    fwrite(text + t.start, 1, t.len, stdout);
    putchar('\n');
  }
  return counts[T_NUM] == 2 && counts[T_IDENT] == 3 && counts[T_OP] == 6 ? 0 : 1;
}
