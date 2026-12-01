// Compiler crash: '__counted_by' written on a struct tag (where it means
// nothing) asserts in Sema::applyPtrCountedByEndedByAttr under -fsafe-c.
#include <stdlib.h>
struct __counted_by(1) job { int n; };
int main(void) {
  struct job j = {0};
  return j.n;
}
