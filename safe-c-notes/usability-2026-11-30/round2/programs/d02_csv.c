/* A CSV reader: quoted fields, doubled quotes, embedded commas. Sums a column. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_FIELDS 8
#define FIELD_SIZE 32

struct row { int n; char field[MAX_FIELDS][FIELD_SIZE]; };

/* Parses one line starting at p; returns where the next line starts, or NULL at the end. */
static const char *_Nullable csv_row(const char *p, struct row *r) {
  if (!*p)
    return NULL;
  r->n = 0;
  for (;;) {
    char *out = r->n < MAX_FIELDS ? r->field[r->n] : NULL;
    size_t len = 0;
    if (*p == '"') {
      p++;
      while (*p) {
        if (*p == '"' && *(p + 1) == '"') {
          p++;
        } else if (*p == '"') {
          p++;
          break;
        }
        if (out && len < FIELD_SIZE - 1)
          out[len++] = *p;
        p++;
      }
    } else {
      while (*p && *p != ',' && *p != '\n') {
        if (out && len < FIELD_SIZE - 1)
          out[len++] = *p;
        p++;
      }
    }
    if (out) {
      out[len] = '\0';
      r->n++;
    }
    if (*p == ',') {
      p++;
      continue;
    }
    if (*p == '\n')
      p++;
    break;
  }
  return p;
}

int main(void) {
  static const char data[] =
      "name,qty,note\n"
      "widget,4,plain\n"
      "\"gadget, large\",10,\"says \"\"hi\"\"\"\n"
      "gizmo,7,\n";
  const char *__null_terminated p = data;
  struct row r;
  long total = 0;
  int rows = 0;
  int note_ok = 0;
  for (;;) {
    const char *__null_terminated _Nullable next = csv_row(p, &r);
    if (!next)
      break;
    p = next;
    rows++;
    if (rows == 1)
      continue;
    if (r.n != 3)
      return 1;
    total += strtol(r.field[1], NULL, 10);
    if (rows == 3)
      note_ok = strcmp(r.field[0], "gadget, large") == 0 && strcmp(r.field[2], "says \"hi\"") == 0;
    printf("%s: %s (%s)\n", r.field[0], r.field[1], r.field[2]);
  }
  if (!note_ok)
    return 1;
  return rows == 4 && total == 21 ? 0 : 1;
}
