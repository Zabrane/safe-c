#include <stdlib.h>
#include <dispatch/dispatch.h>
_Thread_local int t;
static void body(void *_Nullable ctx, size_t i) { t++; }
int main(void) {
  dispatch_apply_f(8, dispatch_get_global_queue(0, 0), NULL, body);
  return 0;
}
