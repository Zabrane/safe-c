/* An undo stack for a small text field: each edit pushes an owned snapshot; undo pops one. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define VEC_NAME snapshots
#define VEC_TYPE char *_Owned _Nullable __null_terminated
#define VEC_BORROW char *_Nullable __null_terminated
#define VEC_OWNED 1
#include "vec.h"

struct field { char text[64]; struct snapshots undo; };

static int field_set(struct field *f, const char *text _Noescape) {
  char *_Owned _Nullable __null_terminated old = strdup(f->text);
  if (!old)
    return 0;
  if (!snapshots_add(&f->undo, old))
    return 0;
  snprintf(f->text, sizeof f->text, "%s", text);
  return 1;
}

static int field_append(struct field *f, const char *more) {
  char next[64];
  size_t have = strnlen(f->text, sizeof f->text - 1);
  memcpy(next, f->text, have);
  snprintf(next + have, sizeof next - have, "%s", more);
  return field_set(f, next);
}

static int field_undo(struct field *f) {
  char *_Owned _Nullable __null_terminated old = snapshots_pop(&f->undo);
  if (!old)
    return 0;
  snprintf(f->text, sizeof f->text, "%s", old);
  free(old);
  return 1;
}

int main(void) {
  struct field f = {"", {0}};
  int ok = field_set(&f, "Hello") && field_append(&f, ", world") && field_append(&f, "!");
  puts(f.text);
  ok = ok && strcmp(f.text, "Hello, world!") == 0;
  ok = ok && field_undo(&f) && strcmp(f.text, "Hello, world") == 0;
  ok = ok && field_set(&f, "Goodbye") && field_undo(&f) && field_undo(&f);
  puts(f.text);
  ok = ok && strcmp(f.text, "Hello") == 0 && f.undo.len == 1;
  ok = ok && field_undo(&f) && !field_undo(&f) && f.text[0] == '\0';
  ok = ok && field_set(&f, "left on the stack");
  snapshots_free(&f.undo);
  return ok ? 0 : 1;
}
