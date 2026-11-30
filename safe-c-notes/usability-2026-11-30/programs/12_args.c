/* Command-line handling over a made-up argv: flags, a number, positionals.
   The made-up argv is an array of structs: a 'const char **' parameter only
   accepts main's own argv. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "text.h"

struct arg {
  const char *_Static s;
};

struct options {
  int verbose;
  long count;
  const char *_Static _Nullable file;
};

static int parse(int argc, const struct arg *__counted_by(argc) argv, struct options *o) {
  for (int i = 1; i < argc; i++) {
    const char *a = argv[i].s;
    if (strcmp(a, "-v") == 0) {
      o->verbose = 1;
    } else if (strcmp(a, "-n") == 0) {
      if (i + 1 >= argc)
        return 0;
      const char *num = argv[++i].s;
      size_t len = strlen(num);
      struct str s = {__null_terminated_to_indexable(num), len};
      if (str_int(s, &o->count) != STR_OK)
        return 0;
    } else if (a[0] == '-') {
      return 0;
    } else {
      o->file = a;
    }
  }
  return 1;
}

int main(void) {
  static const struct arg argv[] = {{"prog"}, {"-v"}, {"-n"}, {"3"}, {"input.txt"}};
  struct options o = {0, 1, NULL};
  if (!parse(5, argv, &o))
    return 1;
  printf("verbose=%d count=%ld file=%s\n", o.verbose, o.count, o.file ? o.file : "(none)");
  return o.verbose == 1 && o.count == 3 && o.file && strcmp(o.file, "input.txt") == 0 ? 0 : 1;
}
