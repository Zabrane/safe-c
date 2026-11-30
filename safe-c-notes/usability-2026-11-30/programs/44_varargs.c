/* A printf-style logger that formats into a buffer and counts messages. */
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

struct logger {
  int count;
  char last[64];
};

static void log_msg(struct logger *l, const char *level, const char *fmt, ...) __attribute__((format(printf, 3, 4)));

_Trusted static void log_msg(struct logger *l, const char *__null_terminated level, const char *fmt, ...) {
  char body[48];
  va_list ap;
  va_start(ap, fmt);
  vsnprintf(body, sizeof body, fmt, ap);
  va_end(ap);
  char line[64];
  snprintf(line, sizeof line, "[%s] %s", level, body);
  memcpy(l->last, line, sizeof l->last);
  l->count++;
  puts(l->last);
}

int main(void) {
  struct logger l = {0, ""};
  log_msg(&l, "info", "started %d workers", 4);
  log_msg(&l, "warn", "disk %s at %d%%", "sda1", 91);
  return l.count == 2 && strcmp(l.last, "[warn] disk sda1 at 91%") == 0 ? 0 : 1;
}
