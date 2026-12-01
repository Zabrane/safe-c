#include <stdlib.h>
#include <unistd.h>
#include <dispatch/dispatch.h>
static void body(void *_Nullable ctx) {
  int *_Nullable p = ctx;
  for (int n = 0; p && n < 100000; n++) p[0] += 1;
}
int main(void) {
  int *_Owned _Nullable c = calloc(1, sizeof(int));
  if (!c) return 1;
  dispatch_async_f(dispatch_get_global_queue(0, 0), c, body);
  for (int n = 0; n < 100000; n++) c[0] += 1;
  usleep(100000);
  free(c);
  return 0;
}
