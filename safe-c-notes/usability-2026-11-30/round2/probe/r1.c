/* A local array of string literals that the program reorders. */
#include <stdio.h>
int main(void) {
  const char *_Static names[] = {"pear", "apple", "fig"};  /* "not owners"; then "a field that is not '_Static'" */
  const char *_Static t = names[0];
  names[0] = names[1];
  names[1] = t;
  puts(names[0]);
  return 0;
}
