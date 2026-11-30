/* Copying a string with its terminator: memcpy(dst, s, strlen(s) + 1).
   Without the conversion: "requires a linear search for the terminator; use
   '__null_terminated_to_indexable()' to perform this conversion explicitly".
   With it, this compiles and then stops at run time: the converted pointer's
   bounds leave the terminator out. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static int copy(char *__counted_by(cap) out, size_t cap, const char *text) {
  size_t n = strlen(text);
  if (n + 1 > cap)
    return 0;
  memcpy(out, __null_terminated_to_indexable(text), n + 1);
  return 1;
}
int main(void) {
  char buf[16];
  if (!copy(buf, sizeof buf, "hello"))
    return 1;
  puts(buf);
  return 0;
}
