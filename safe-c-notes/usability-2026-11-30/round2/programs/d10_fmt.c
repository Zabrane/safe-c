/* A small logger with its own printf-style function into a fixed buffer, with levels and truncation. */
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

enum level { LOG_DEBUG, LOG_INFO, LOG_WARN, LOG_ERROR };

struct logbuf { char text[96]; size_t len; int dropped; };

static const char *_Static level_name(enum level l) {
  switch (l) {
  case LOG_DEBUG: return "debug";
  case LOG_INFO: return "info";
  case LOG_WARN: return "warn";
  case LOG_ERROR: return "error";
  }
  return "?";
}

__attribute__((format(printf, 3, 4)))
_Trusted static void log_msg(struct logbuf *b, enum level l, const char *fmt, ...) {
  char line[48];
  va_list ap;
  int n = snprintf(line, sizeof line, "[%s] ", level_name(l));
  va_start(ap, fmt);
  vsnprintf(line + n, sizeof line - (size_t)n, fmt, ap);
  va_end(ap);
  size_t len = strlen(line);
  if (b->len + len + 2 > sizeof b->text) {
    b->dropped++;
    return;
  }
  memcpy(b->text + b->len, line, len);
  b->len += len;
  b->text[b->len++] = '\n';
  b->text[b->len] = '\0';
}

static int contains(const char *hay _Noescape, const char *needle) {
  return strstr(hay, needle) != NULL;
}

int main(void) {
  struct logbuf b = {"", 0, 0};
  log_msg(&b, LOG_INFO, "started pid=%d", 42);
  log_msg(&b, LOG_WARN, "disk %s at %d%%", "sda1", 91);
  log_msg(&b, LOG_ERROR, "a very long message that will be cut off by the line buffer %d", 12345);
  log_msg(&b, LOG_DEBUG, "this one does not fit %s", "at all, so it is dropped");
  char text[sizeof b.text];
  memcpy(text, b.text, sizeof text);
  fputs(text, stdout);
  if (b.dropped != 1)
    return 1;
  return contains(text, "[warn] disk sda1 at 91%\n") && contains(text, "pid=42") ? 0 : 1;
}
