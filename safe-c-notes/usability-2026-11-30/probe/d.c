#include <stdlib.h>
#include <string.h>
int flag(void) {
  const char *_Nullable v = getenv("DEBUG");
  return v && (strcmp(v, "1") == 0 || strcmp(v, "true") == 0);
}
