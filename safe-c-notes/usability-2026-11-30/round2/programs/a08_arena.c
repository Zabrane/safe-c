/* A bump arena that owns one block: strings are copied in and named by their offset. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct arena {
  size_t cap;
  char *_Owned _Nullable __counted_by(cap) base;
  size_t used;
};

#define NO_STRING ((size_t)-1)

static int arena_init(struct arena *a, size_t cap) {
  char *_Owned _Nullable p = calloc(cap, 1);
  if (!p)
    return 0;
  free(_Take(a->base));
  _Set(a->base, a->cap, p, cap);
  a->used = 0;
  return 1;
}

/* Copies s in and returns where it is, or NO_STRING if the arena is full. */
static size_t arena_strdup(struct arena *a, const char *s) {
  size_t n = strlen(s) + 1;
  if (!a->base || a->used > a->cap || n > a->cap - a->used)
    return NO_STRING;
  size_t at = a->used;
  memcpy(a->base + at, __null_terminated_to_indexable(s), n - 1);
  a->base[at + n - 1] = '\0';
  a->used += n;
  return at;
}

static void arena_print(const struct arena *a, size_t at) {
  if (!a->base || at >= a->used)
    return;
  fputs(a->base + at, stdout);
}

static void arena_reset(struct arena *a) { a->used = 0; }

static void arena_free(struct arena *_Empties a) {
  free(_Take(a->base));
  a->used = 0;
}

int main(void) {
  struct arena a = {0};
  if (!arena_init(&a, 32)) {
    arena_free(&a);
    return 1;
  }
  size_t first = arena_strdup(&a, "alpha");
  size_t second = arena_strdup(&a, "beta");
  size_t third = arena_strdup(&a, "a string that is too long to fit in it");
  size_t fourth = arena_strdup(&a, "gamma");
  int ok = first == 0 && second == 6 && third == NO_STRING && fourth == 11 && a.used == 17;
  arena_print(&a, first);
  putchar(' ');
  arena_print(&a, second);
  putchar(' ');
  arena_print(&a, fourth);
  putchar('\n');
  arena_reset(&a);
  ok = ok && arena_strdup(&a, "delta") == 0;
  arena_free(&a);
  return ok ? 0 : 1;
}
