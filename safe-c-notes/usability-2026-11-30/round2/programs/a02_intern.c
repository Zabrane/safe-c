/* A string interner: each distinct string is stored once and named by a small number. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define VEC_NAME names
#define VEC_TYPE char *_Owned _Nullable __null_terminated
#define VEC_BORROW char *_Nullable __null_terminated
#define VEC_OWNED 1
#include "vec.h"

struct interner { struct names names; };

/* The id of s, adding it if it is new; -1 if there is no memory. */
static int intern(struct interner *in, const char *s) {
  for (size_t i = 0; i < in->names.len; i++) {
    const char *__null_terminated _Nullable have = names_at(&in->names, i);
    if (have && strcmp(have, s) == 0)
      return (int)i;
  }
  char *_Owned _Nullable __null_terminated copy = strdup(s);
  if (!copy)
    return -1;
  if (!names_add(&in->names, copy))
    return -1;
  return (int)in->names.len - 1;
}

static const char *lookup(const struct interner *in, int id) {
  const char *__null_terminated _Nullable s = id >= 0 ? names_at(&in->names, (size_t)id) : NULL;
  if (s)
    return s;
  return "?";
}

int main(void) {
  static const char *const words[] = {"red", "green", "red", "blue", "green", "red", "cyan"};
  struct interner in = {0};
  int ids[7];
  for (int i = 0; i < 7; i++) {
    ids[i] = intern(&in, words[i]);
    if (ids[i] < 0) {
      names_free(&in.names);
      return 1;
    }
  }
  for (int i = 0; i < 7; i++)
    printf("%d=%s ", ids[i], lookup(&in, ids[i]));
  printf("\n");
  int ok = in.names.len == 4 && ids[0] == ids[2] && ids[2] == ids[5] && ids[1] == ids[4] && ids[6] == 3 &&
           strcmp(lookup(&in, ids[3]), "blue") == 0 && strcmp(lookup(&in, 99), "?") == 0;
  names_free(&in.names);
  return ok ? 0 : 1;
}
