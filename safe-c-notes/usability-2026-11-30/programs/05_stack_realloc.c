/* A growable int stack, grown by hand with realloc. */
#include <stdio.h>
#include <stdlib.h>

struct stack {
  size_t cap;
  int *_Owned _Nullable __counted_by(cap) p;
  size_t len;
};

static int stack_push(struct stack *s, int v) {
  if (s->len == s->cap) {
    size_t cap = s->cap ? s->cap * 2 : 4;
    int *_Owned _Nullable bigger = realloc(_Take(s->p), cap * sizeof(int));
    if (!bigger)
      return 0;
    s->p = bigger;
    s->cap = cap;
  }
  if (!s->p)
    return 0;
  s->p[s->len++] = v;
  return 1;
}

static int stack_pop(struct stack *s, int *out) {
  if (s->len == 0 || !s->p)
    return 0;
  *out = s->p[--s->len];
  return 1;
}

static void stack_free(struct stack *_Empties s) {
  free(_Take(s->p));
  s->len = 0;
}

int main(void) {
  struct stack s = {0};
  for (int i = 0; i < 100; i++)
    if (!stack_push(&s, i)) {
      stack_free(&s);
      return 1;
    }
  int v, sum = 0;
  while (stack_pop(&s, &v))
    sum += v;
  stack_free(&s);
  printf("%d\n", sum);
  return sum == 4950 ? 0 : 1;
}
