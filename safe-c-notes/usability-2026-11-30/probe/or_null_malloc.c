// Control for or_null_test.c: the same || test on a malloc result builds.
#include <stdlib.h>
int main(int argc, char **argv) {
  (void)argv;
  int *_Owned _Nullable x = malloc(sizeof(int));
  if (argc < 0 || !x) {
    free(x);
    return 1;
  }
  *x = 7;
  int v = *x;
  free(x);
  return v == 7 ? 0 : 1;
}
