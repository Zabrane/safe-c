// Safe C 2026-11-30: after `if (r < 0 || !x) return`, x is non-null, yet the
// checker says x "may be null after the call to make" when x was set through
// an owner out parameter. Writing `if (!x)` on its own works (-DSPLIT), and the
// same `||` test on a malloc result works (or_null_malloc.c).
//   clang -fsafe-c or_null_test.c         -> error at line 31
//   clang -fsafe-c -DSPLIT or_null_test.c -> builds, exits 0
#include <stdlib.h>

_Trusted static int make(int *_Owned _Nullable *p) {
  if (!*p)
    *p = malloc(sizeof(int));
  return 0;
}

int main(void) {
  int *__single _Owned _Nullable x = NULL;
  int r = make(&x);
#ifdef SPLIT
  if (!x)
    return 1;
  if (r < 0) {
    free(x);
    return 1;
  }
#else
  if (r < 0 || !x) {
    free(x);
    return 1;
  }
#endif
  *x = 7;
  int v = *x;
  free(x);
  return v == 7 ? 0 : 1;
}
