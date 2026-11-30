/* Parse a JSON document with json.h and print it back, indented. */
#include "json.h"

static void indent(int depth) {
  for (int i = 0; i < depth; i++)
    fputs("  ", stdout);
}

static void print_text(struct str s) {
  putchar('"');
  for (size_t i = 0; i < s.len; i++) {
    char c = s.p[i];
    if (c == '"' || c == '\\')
      printf("\\%c", c);
    else if (c == '\n')
      fputs("\\n", stdout);
    else
      putchar(c);
  }
  putchar('"');
}

static int print_value(const struct json *j, size_t i, int depth) {
  struct json_value v = json_at(j, i);
  int count = 1;
  switch (v.kind) {
  case JSON_NULL: fputs("null", stdout); break;
  case JSON_BOOL: fputs(v.truth ? "true" : "false", stdout); break;
  case JSON_NUMBER: printf("%g", v.number); break;
  case JSON_TEXT: print_text(json_text(j, i)); break;
  case JSON_ARRAY:
  case JSON_OBJECT: {
    int object = v.kind == JSON_OBJECT;
    putchar(object ? '{' : '[');
    for (size_t k = v.first; k; k = json_at(j, k).next) {
      putchar('\n');
      indent(depth + 1);
      if (object) {
        print_text(json_key(j, k));
        fputs(": ", stdout);
      }
      count += print_value(j, k, depth + 1);
      if (json_at(j, k).next)
        putchar(',');
    }
    if (v.first) {
      putchar('\n');
      indent(depth);
    }
    putchar(object ? '}' : ']');
    break;
  }
  }
  return count;
}

int main(void) {
  struct json j = {0};
  struct str doc = STR("{\"name\":\"Ada\",\"age\":36,\"tags\":[\"math\",\"engines\"],"
                       "\"address\":{\"city\":\"London\",\"zip\":null},\"active\":true,\"empty\":[]}");
  if (!json_parse(&j, doc, NULL)) {
    json_free(&j);
    return 1;
  }
  int count = print_value(&j, 0, 0);
  putchar('\n');
  struct str city = json_text(&j, json_get(&j, json_get(&j, 0, STR("address")), STR("city")));
  int ok = count == 11 && str_eq(city, STR("London")) && json_number(&j, json_get(&j, 0, STR("age"))) == 36;
  json_free(&j);
  return ok ? 0 : 1;
}
