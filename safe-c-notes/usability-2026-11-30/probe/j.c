#include <string.h>
typedef int (*binop)(int, int);
static int add(int a, int b) { return a + b; }
static int sub(int a, int b) { return a - b; }
struct command { const char *_Static name; binop fn; };
static const struct command commands[] = {{"add", add}, {"sub", sub}};
static binop _Nullable lookup(const char *name) {
  for (size_t i = 0; i < 2; i++)
    if (strcmp(commands[i].name, name) == 0)
      return commands[i].fn;
  return NULL;
}
int main(void) {
  binop _Nullable f = lookup("add");
  return f ? f(1, 2) - 3 : 1;
}
