#include <stdio.h>
#include <stdlib.h>
#include <string.h>
char *_Owned _Nullable __null_terminated make(int id) {
  char tmp[32];
  snprintf(tmp, sizeof tmp, "item-%d", id);
  return strdup(tmp);
}
char *_Owned _Nullable make2(int id) {
  char *_Owned _Nullable s = malloc(32);
  if (!s) return NULL;
  snprintf(s, 32, "item-%d", id);
  return s;
}
int main(void) {
  char *_Owned _Nullable s = make2(3);
  if (s) puts(s);
  free(s);
  char *_Owned _Nullable __null_terminated t = make(3);
  if (t) puts(t);
  free(t);
  return 0;
}
