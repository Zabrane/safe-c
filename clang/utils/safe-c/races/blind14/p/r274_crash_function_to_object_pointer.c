// Compiler crash: a library function's name used to initialize an object
// pointer asserts in Sema::TryFixAssigningSingleOpaquePtrToImplicitIndexablePtr.
#include <stdlib.h>
int main(void) {
  void *p = calloc;
  return p == NULL;
}
