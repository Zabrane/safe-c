/* Swap and rotate heap strings held by a struct. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct slots {
  char *_Owned _Nullable __null_terminated a;
  char *_Owned _Nullable __null_terminated b;
  char *_Owned _Nullable __null_terminated c;
};

static void swap_ab(struct slots *s) {
  char *_Owned _Nullable __null_terminated tmp = _Take(s->a);
  s->a = _Take(s->b);
  s->b = tmp;
}

static void rotate(struct slots *s) {
  char *_Owned _Nullable __null_terminated tmp = _Take(s->a);
  s->a = _Take(s->b);
  s->b = _Take(s->c);
  s->c = tmp;
}

static void slots_free(struct slots *_Empties s) {
  free(_Take(s->a));
  free(_Take(s->b));
  free(_Take(s->c));
}

int main(void) {
  struct slots s = {strdup("one"), strdup("two"), strdup("three")};
  if (!s.a || !s.b || !s.c) {
    slots_free(&s);
    return 1;
  }
  swap_ab(&s); /* two one three */
  rotate(&s);  /* one three two */
  int ok = s.a && s.b && s.c && strcmp(s.a, "one") == 0 && strcmp(s.b, "three") == 0 && strcmp(s.c, "two") == 0;
  if (s.a && s.b && s.c)
    printf("%s %s %s\n", s.a, s.b, s.c);
  slots_free(&s);
  return ok ? 0 : 1;
}
