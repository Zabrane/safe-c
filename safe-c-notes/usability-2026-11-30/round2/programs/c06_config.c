/* key=value config reader over a string, into a fixed table. */
#include <stdio.h>
#include <string.h>
#include "text.h"

#define MAX_ENTRIES 16

struct entry { char key[24]; char value[40]; };
struct config { struct entry e[MAX_ENTRIES]; int n; };

static void copy_str(char *__counted_by(dstsz) dst, size_t dstsz, struct str s) {
  size_t n = s.len;
  if (n >= dstsz)
    n = dstsz - 1;
  memcpy(dst, s.p, n);
  dst[n] = '\0';
}

/* 0, or the number of the first bad line. */
static int config_parse(struct config *c, struct str src) {
  int line = 0;
  for (struct str rest = src; rest.len; rest = str_after(rest, '\n')) {
    line++;
    struct str l = str_trim(str_before(rest, '\n'));
    if (l.len == 0 || l.p[0] == '#')
      continue;
    size_t eq = str_find(l, '=');
    if (eq == l.len || c->n == MAX_ENTRIES)
      return line;
    struct entry *e = &c->e[c->n++];
    copy_str(e->key, sizeof e->key, str_trim(str_part(l, 0, eq)));
    copy_str(e->value, sizeof e->value, str_trim(str_part(l, eq + 1, l.len)));
  }
  return 0;
}

/* Copies the value (or dflt) into out. */
static void config_get(const struct config *c, const char *key, const char *dflt,
                       char *__counted_by(n) out, size_t n) {
  for (int i = 0; i < c->n; i++)
    if (strcmp(c->e[i].key, key) == 0) {
      size_t len = strnlen(c->e[i].value, sizeof c->e[i].value);
      if (len >= n)
        len = n ? n - 1 : 0;
      memcpy(out, c->e[i].value, len);
      if (n)
        out[len] = '\0';
      return;
    }
  snprintf(out, n, "%s", dflt);
}

int main(void) {
  static const char src[] =
      "# server settings\n"
      "host = example.org\n"
      "port=8080\n"
      "\n"
      "  name =  My Server  \n"
      "empty=\n";
  struct config c = {0};
  int bad = config_parse(&c, STR(src));
  if (bad)
    return 1;
  char host[40], port[40], name[40], empty[40], missing[40];
  config_get(&c, "host", "?", host, sizeof host);
  config_get(&c, "port", "?", port, sizeof port);
  config_get(&c, "name", "?", name, sizeof name);
  config_get(&c, "empty", "?", empty, sizeof empty);
  config_get(&c, "missing", "default", missing, sizeof missing);
  printf("host=[%s] port=[%s] name=[%s] empty=[%s] missing=[%s]\n", host, port, name, empty, missing);
  if (strcmp(name, "My Server") != 0)
    return 1;
  struct config c2 = {0};
  return config_parse(&c2, STR("ok=1\nbroken line\n")) == 2 ? 0 : 1;
}
