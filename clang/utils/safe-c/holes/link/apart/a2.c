/* sees node opaque; uses only the second library */
#include <stdlib.h>
struct node;
struct node *_Owned _Nullable n2_new(long b);
long n2_get(const struct node *n);
long a2(void) {
  struct node *_Owned _Nullable n = n2_new(2);
  if (!n) return 0;
  long v = n2_get(n);
  free(n);
  return v;
}
