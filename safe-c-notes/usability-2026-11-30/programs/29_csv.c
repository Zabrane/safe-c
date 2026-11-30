/* Parse CSV text: rows, fields, a numeric column summed, a header skipped. */
#include <stdio.h>
#include "text.h"

struct _View row {
  int ok;
  const char *__counted_by(name_len) name;
  size_t name_len;
  long qty;
  long price;
};

static struct row parse_row(struct str line) {
  struct row out = {0, "", 0, 0, 0};
  struct str rest = line;
  struct str name = str_trim(str_before(rest, ','));
  _Set(out.name, out.name_len, name.p, name.len);
  rest = str_after(rest, ',');
  if (str_int(str_trim(str_before(rest, ',')), &out.qty) != STR_OK)
    return out;
  rest = str_after(rest, ',');
  if (str_int(str_trim(rest), &out.price) != STR_OK)
    return out;
  out.ok = 1;
  return out;
}

int main(void) {
  struct str csv = STR("name,qty,price\n"
                       "widget, 4, 25\n"
                       "gadget, 10, 3\n"
                       "broken, x, 1\n"
                       "gizmo, 1, 100\n");
  long total = 0;
  int rows = 0, bad = 0, first = 1;
  for (struct str rest = csv; rest.len; rest = str_after(rest, '\n')) {
    struct str line = str_before(rest, '\n');
    if (first) {
      first = 0;
      continue;
    }
    struct row r = parse_row(line);
    if (!r.ok) {
      bad++;
      continue;
    }
    rows++;
    total += r.qty * r.price;
    str_write((struct str){r.name, r.name_len}, "\n", stdout);
  }
  printf("%d rows, %d bad, total %ld\n", rows, bad, total);
  return rows == 3 && bad == 1 && total == 230 ? 0 : 1;
}
