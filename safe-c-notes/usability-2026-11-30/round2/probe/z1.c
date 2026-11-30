/* "Is the whole string consumed?": reading the terminator through the conversion the compiler suggests. */
#include <stdio.h>
#include <string.h>
static int all_digits_prefix(const char *s, size_t n) {
  /* s[n] is rejected ("array subscript on '__terminated_by' pointer 's' is not allowed");
     the compiler's other messages point at __null_terminated_to_indexable */
  const char *b = __null_terminated_to_indexable(s);
  return b[n] == '\0';     /* n == strlen(s): a correct read of the terminator */
}
int main(void) {
  printf("%d\n", all_digits_prefix("123", 3));
  return 0;
}
