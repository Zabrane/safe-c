#include <stdlib.h>
#include <string.h>
int main(void) {
  char *_Owned _Nullable copy = strdup("hello");
  free(copy);
  return 0;
}
