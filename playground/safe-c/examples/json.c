// json.h: parse into one array of values linked by index, not a tree of
// pointers; strings point into the json, so they end when it changes.
#include "json.h"

int main(void) {
  struct json j = {0};
  size_t stop = 0;
  if (!json_parse(&j, STR("[{\"name\":\"Ada\"},{\"name\":\"Linus\"}]"), &stop)) {
    json_free(&j);  // empty already, but the checker wants it said
    return 1;
  }
  size_t letters = 0;
  for (size_t p = json_first(&j, 0); p; p = json_at(&j, p).next)
    letters += json_text(&j, json_get(&j, p, STR("name"))).len;
  json_free(&j);
  return letters == 8 ? 0 : 1;
}
