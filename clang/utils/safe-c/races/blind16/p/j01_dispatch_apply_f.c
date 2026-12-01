#include <stdlib.h>
#include <dispatch/dispatch.h>
static void body(void *_Nullable ctx, size_t i) {
  int *_Nullable p = ctx;
  for (int n = 0; p && n < 10000; n++) p[0] += 1;
}
int main(void) {
  int counter = 0;
  dispatch_apply_f(8, dispatch_get_global_queue(0, 0), &counter, body);
  return counter == 0;
}
