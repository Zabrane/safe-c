/* Copy a string field into the caller's buffer. */
#include <stdio.h>
#include <string.h>
struct rec { char name[16]; int id; };
static void get_name(const struct rec *r, char *__counted_by(n) out, size_t n) {
#if defined(A)
  snprintf(out, n, "%s", r->name);
#elif defined(B)
  strlcpy(out, r->name, n);
#else
  size_t len = strnlen(r->name, sizeof r->name);
  if (len >= n) len = n ? n - 1 : 0;
  memcpy(out, r->name, len);
  if (n) out[len] = '\0';
#endif
}
int main(void) {
  struct rec r = {"ada", 1};
  char buf[16];
  get_name(&r, buf, sizeof buf);
  puts(buf);
  return strcmp(buf, "ada") != 0;
}
