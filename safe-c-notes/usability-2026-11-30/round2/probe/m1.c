/* strncmp for a prefix test. */
#include <stdio.h>
#include <string.h>
int main(void) {
  char line[32] = "GET /index.html";
  int is_get = strncmp(line, "GET ", 4) == 0;
  printf("%d\n", is_get);
  return is_get ? 0 : 1;
}
