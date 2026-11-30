/* Option parsing over a made-up argv: short flags, grouped flags, values, "--". */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "text.h"

struct opts {
  int verbose;
  int force;
  long count;
  const char *_Static output;
  const char *_Static files[8];
  int nfiles;
};

#define MAX_ARGS 16
struct args { int argc; const char *_Static argv[MAX_ARGS]; };

static int parse(const struct args *args, struct opts *o) {
  int argc = args->argc;
  int i = 1;
  for (; i < argc; i++) {
    const char *a = args->argv[i];
    if (strcmp(a, "--") == 0) {
      i++;
      break;
    }
    if (*a != '-' || *(a + 1) == '\0')
      break;
    for (const char *f = a + 1; *f; f++) {
      switch (*f) {
      case 'v': o->verbose++; break;
      case 'f': o->force = 1; break;
      case 'n':
      case 'o': {
        const char *__null_terminated _Nullable val = *(f + 1) ? f + 1 : (i + 1 < argc ? args->argv[++i] : NULL);
        if (!val)
          return -1;
        if (*f == 'n') {
          size_t vlen = strlen(val);
          struct str num = {__null_terminated_to_indexable(val), vlen};
          if (str_int(num, &o->count) != STR_OK)
            return -1;
        } else {
          o->output = val;
        }
        goto next;
      }
      default:
        return -1;
      }
    }
  next:;
  }
  for (; i < argc && o->nfiles < 8; i++)
    o->files[o->nfiles++] = args->argv[i];
  return 0;
}

int main(void) {
  struct args args = {8, {"prog", "-vvf", "-n", "12", "-oout.txt", "--", "-x", "b.c", NULL}};
  struct opts o = {0};
  if (parse(&args, &o) != 0)
    return 1;
  printf("v=%d f=%d n=%ld o=%s files=%d\n", o.verbose, o.force, o.count,
         o.output ? o.output : "(none)", o.nfiles);
  for (int i = 0; i < o.nfiles; i++)
    printf("  %s\n", o.files[i]);
  if (o.verbose != 2 || !o.force || o.count != 12 || o.nfiles != 2)
    return 1;
  return strcmp(o.files[0], "-x") == 0 ? 0 : 1;
}
