/* A function that allocates its result and hands it back through an out parameter. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Makes "<greeting>, <name>!" in a new string: 0 and *out, or -1. */
static int greet(const char *greeting, const char *name, char *_Owned _Nullable __null_terminated *out) {
  size_t n = strlen(greeting) + strlen(name) + 4;
  char *_Owned _Nullable s = malloc(n);
  if (!s)
    return -1;
  snprintf(s, n, "%s, %s!", greeting, name);
  free(_Take(*out));
  __unsafe { *out = __unsafe_null_terminated_from_indexable(s); }
  return 0;
}

int main(void) {
  char *__single _Owned _Nullable __null_terminated msg = NULL;
  if (greet("Hello", "world", &msg) != 0) {
    free(msg);
    return 1;
  }
  int ok = msg && strcmp(msg, "Hello, world!") == 0;
  if (msg)
    puts(msg);
  free(msg);
  return ok ? 0 : 1;
}
