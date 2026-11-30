/* Appending a local array to the caller's buffer with snprintf(out + used, cap - used, ...). */
#include <stdio.h>
static void label(char *__counted_by(cap) out, size_t cap, int id) {
  char tag[8];
  tag[0] = (char)('a' + id % 26);
  tag[1] = '\0';
  if (cap < 2)
    return;
  out[0] = '#';
#ifdef WHOLE
  snprintf(out, cap, "<%s>", tag);           /* accepted */
#else
  snprintf(out + 1, cap - 1, "<%s>", tag);   /* rejected: "this argument could change it after that" */
#endif
}
int main(void) {
  char buf[16];
  label(buf, sizeof buf, 2);
  puts(buf);
  return 0;
}
