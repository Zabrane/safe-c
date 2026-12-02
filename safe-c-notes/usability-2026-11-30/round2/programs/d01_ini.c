/* A tiny INI parser with a callback per key, sections, comments and quoted values. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "text.h"

struct settings { int width, height; char title[32]; int fullscreen; };

typedef int (*ini_handler)(struct settings *user, const char *section _Noescape, const char *key _Noescape,
                           const char *value _Noescape);

static void copy_str(char *__counted_by(cap) dst, size_t cap, struct str s) {
  size_t n = s.len < cap - 1 ? s.len : cap - 1;
  memcpy(dst, s.p, n);
  dst[n] = '\0';
}

/* Returns 0, or the first line that could not be parsed. */
static int ini_parse(struct str text, ini_handler handler, struct settings *user) {
  char section[32] = "", key[32], value[64];
  int lineno = 0, error = 0;
  for (struct str rest = text; rest.len; rest = str_after(rest, '\n')) {
    struct str line = str_trim(str_before(rest, '\n'));
    lineno++;
    if (line.len == 0 || line.p[0] == ';' || line.p[0] == '#')
      continue;
    if (line.p[0] == '[') {
      size_t close = str_find(line, ']');
      if (close == line.len) {
        if (!error)
          error = lineno;
        continue;
      }
      copy_str(section, sizeof section, str_part(line, 1, close - 1));
      continue;
    }
    size_t eq = str_find(line, '=');
    if (eq == line.len) {
      if (!error)
        error = lineno;
      continue;
    }
    struct str v = str_trim(str_part(line, eq + 1, line.len));
    if (v.len >= 2 && v.p[0] == '"' && v.p[v.len - 1] == '"')
      v = str_part(v, 1, v.len - 2);
    copy_str(key, sizeof key, str_trim(str_part(line, 0, eq)));
    copy_str(value, sizeof value, v);
    if (!handler(user, section, key, value) && !error)
      error = lineno;
  }
  return error;
}

static int on_key(struct settings *s, const char *section _Noescape, const char *key _Noescape,
                  const char *value _Noescape) {
  if (strcmp(section, "window") == 0 && strcmp(key, "width") == 0)
    s->width = (int)strtol(value, NULL, 10);
  else if (strcmp(section, "window") == 0 && strcmp(key, "height") == 0)
    s->height = (int)strtol(value, NULL, 10);
  else if (strcmp(section, "window") == 0 && strcmp(key, "title") == 0)
    snprintf(s->title, sizeof s->title, "%s", value);
  else if (strcmp(section, "video") == 0 && strcmp(key, "fullscreen") == 0)
    s->fullscreen = strcmp(value, "yes") == 0;
  else
    return 0;
  return 1;
}

int main(void) {
  static const char text[] =
      "; settings\n"
      "[window]\n"
      "width = 800\n"
      "height=600\n"
      "title = \"My Game\"\n"
      "\n"
      "[video]\n"
      "fullscreen = yes\n";
  struct settings s = {0, 0, "", 0};
  int err = ini_parse(STR(text), on_key, &s);
  printf("%dx%d '%s' fullscreen=%d err=%d\n", s.width, s.height, s.title, s.fullscreen, err);
  if (err || s.width != 800 || s.height != 600 || !s.fullscreen || strcmp(s.title, "My Game") != 0)
    return 1;
  return ini_parse(STR("[a]\nbroken\n"), on_key, &s) == 2 ? 0 : 1;
}
