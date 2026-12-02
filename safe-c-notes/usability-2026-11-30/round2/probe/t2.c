/* A made-up argv handed to a function that takes argv. */
#include <stdio.h>
#include <string.h>
static int has(int argc, const char *__null_terminated _Static const *__counted_by(argc) argv, const char *name) {
  for (int i = 1; i < argc; i++)
    if (strcmp(argv[i], name) == 0)
      return 1;
  return 0;
}
int main(void) {
#ifdef A
  const char *argv[] = {"prog", "-v", "x"};
#elif defined(B)
  static const char *const argv[] = {"prog", "-v", "x"};
#else
  static const char *_Static const argv[] = {"prog", "-v", "x"};
#endif
  return has(3, argv, "-v") ? 0 : 1;
}
