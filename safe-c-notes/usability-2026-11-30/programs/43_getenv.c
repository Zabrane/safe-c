/* Read configuration from the environment, with defaults. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "text.h"

static long env_long(const char *name, long fallback) {
  const char *_Nullable v = getenv(name);
  if (!v)
    return fallback;
  char copy[32];
  snprintf(copy, sizeof copy, "%s", v);
  long n;
  size_t len = strlen(copy);
  struct str s = {copy, len};
  return str_int(s, &n) == STR_OK ? n : fallback;
}

static int env_flag(const char *name) {
  const char *_Nullable v = getenv(name);
  if (!v)
    return 0;
  char copy[8];
  snprintf(copy, sizeof copy, "%s", v);
  return strcmp(copy, "1") == 0 || strcmp(copy, "true") == 0;
}

int main(void) {
  long port = env_long("USABILITY_43_NO_SUCH_PORT", 8080);
  int debug = env_flag("USABILITY_43_NO_SUCH_DEBUG");
  const char *_Nullable home = getenv("USABILITY_43_NO_SUCH_HOME");
  char dir[64];
  snprintf(dir, sizeof dir, "%s/.config", home ? home : "/tmp");
  printf("%ld %d %s\n", port, debug, dir);
  return port == 8080 && !debug && strcmp(dir, "/tmp/.config") == 0 ? 0 : 1;
}
