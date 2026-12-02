/* strdup into an owner. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(void) {
#ifdef FIXED
  char *_Owned _Nullable __null_terminated copy = strdup("hello");
#else
  char *_Owned _Nullable copy = strdup("hello");   /* "keep it in an '_Owned' variable": it is one */
#endif
  if (!copy)
    return 1;
  puts(copy);
  free(copy);
  return 0;
}
