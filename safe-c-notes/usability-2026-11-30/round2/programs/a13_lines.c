/* A line buffer as an editor keeps one: an array of owned lines with insert, delete and join. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct doc {
  size_t cap;
  char *_Owned _Nullable __null_terminated *_Owned _Nullable __counted_by(cap) line;
  size_t count;
};

static int doc_reserve(struct doc *d, size_t want) {
  if (d->line && want <= d->cap)
    return 1;
  size_t cap = want * 2 + 4;
  char *_Owned _Nullable __null_terminated *_Owned _Nullable bigger = calloc(cap, sizeof *bigger);
  if (!bigger)
    return 0;
  for (size_t i = 0; d->line && i < d->count; i++)
    bigger[i] = _Take(d->line[i]);
  free(_Take(d->line));
  _Set(d->line, d->cap, bigger, cap);
  return 1;
}

/* Inserts a copy of text before line 'at'. */
static int doc_insert(struct doc *d, size_t at, const char *text) {
  if (at > d->count || !doc_reserve(d, d->count + 1) || !d->line)
    return 0;
  char *_Owned _Nullable __null_terminated copy = strdup(text);
  if (!copy)
    return 0;
  for (size_t i = d->count; i > at; i--)
    d->line[i] = _Take(d->line[i - 1]);
  d->line[at] = copy;
  d->count++;
  return 1;
}

static int doc_delete(struct doc *d, size_t at) {
  if (!d->line || at >= d->count)
    return 0;
  free(_Take(d->line[at]));
  for (size_t i = at; i + 1 < d->count; i++)
    d->line[i] = _Take(d->line[i + 1]);
  d->count--;
  return 1;
}

/* Joins line at+1 onto line at. */
static int doc_join(struct doc *d, size_t at) {
  if (!d->line || at + 1 >= d->count)
    return 0;
  const char *__null_terminated _Nullable a = d->line[at];
  const char *__null_terminated _Nullable b = d->line[at + 1];
  if (!a || !b)
    return 0;
  char *_Owned _Nullable __null_terminated joined = NULL;
  if (asprintf(&joined, "%s %s", a, b) < 0 || !joined)
    return 0;
  free(_Take(d->line[at]));
  d->line[at] = joined;
  return doc_delete(d, at + 1);
}

static void doc_free(struct doc *_Empties d) {
  for (size_t i = 0; d->line && i < d->count; i++)
    free(_Take(d->line[i]));
  free(_Take(d->line));
  d->count = 0;
}

int main(void) {
  struct doc d = {0};
  int ok = doc_insert(&d, 0, "world") && doc_insert(&d, 0, "hello") && doc_insert(&d, 2, "last") &&
           doc_insert(&d, 1, "big") && doc_insert(&d, 1, "extra");
  for (int i = 0; ok && i < 10; i++)
    ok = doc_insert(&d, d.count, "filler");
  ok = ok && d.count == 15;
  ok = ok && doc_delete(&d, 1) && doc_join(&d, 0) && doc_join(&d, 0);
  while (ok && d.count > 2)
    ok = doc_delete(&d, d.count - 1);
  for (size_t i = 0; d.line && i < d.count; i++) {
    const char *__null_terminated _Nullable s = d.line[i];
    printf("%zu: %s\n", i, s ? s : "");
  }
  const char *__null_terminated _Nullable first = d.line && d.count > 0 ? d.line[0] : NULL;
  const char *__null_terminated _Nullable second = d.line && d.count > 1 ? d.line[1] : NULL;
  ok = ok && first && strcmp(first, "hello big world") == 0 && second && strcmp(second, "last") == 0;
  doc_free(&d);
  return ok ? 0 : 1;
}
