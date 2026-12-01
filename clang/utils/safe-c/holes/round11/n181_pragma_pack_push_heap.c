#include <stdio.h>
#include <stdlib.h>
#pragma pack(push, 1)
struct rec { char tag; long val; };
#pragma pack(pop)
static void set(long *v, long x) { *v = x; }
int main(void) {
  struct rec *_Nullable r = calloc(4, sizeof(struct rec));
  if (!r) return 1;
  set(&r[2].val, 7);
  printf("%ld\n", r[2].val);
  free(r);
  return 0;
}
