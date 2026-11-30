/* grep -n -i for a fixed word over fixed text, line by line into a buffer. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

static const char text[] =
    "Error: disk full\n"
    "info: started\n"
    "warning: low memory\n"
    "ERROR: cannot open file\n"
    "info: done\n";

static int contains_nocase(const char *hay _Noescape, const char *needle) {
  for (; *hay; hay++) {
    const char *__null_terminated h = hay;
    const char *__null_terminated n = needle;
    while (*n && *h && tolower((unsigned char)*h) == tolower((unsigned char)*n)) {
      h++;
      n++;
    }
    if (!*n)
      return 1;
  }
  return 0;
}

/* Copies the next line into buf; returns the rest, or NULL at the end. */
static const char *_Nullable next_line(const char *p, char *__counted_by(n) buf, size_t n) {
  if (!*p)
    return NULL;
  size_t i = 0;
  while (*p && *p != '\n') {
    if (i + 1 < n)
      buf[i++] = *p;
    p++;
  }
  buf[i] = '\0';
  return *p ? p + 1 : p;
}

int main(void) {
  char line[80];
  int lineno = 0, hits = 0;
  const char *__null_terminated p = text;
  for (;;) {
    const char *__null_terminated _Nullable rest = next_line(p, line, sizeof line);
    if (!rest)
      break;
    p = rest;
    lineno++;
    if (contains_nocase(line, "error")) {
      printf("%d:%s\n", lineno, line);
      hits++;
    }
  }
  return hits == 2 && lineno == 5 ? 0 : 1;
}
