/* A command table: names mapped to functions through function pointers. */
#include <stdio.h>
#include <string.h>

typedef int (*binop)(int, int);

static int add(int a, int b) { return a + b; }
static int sub(int a, int b) { return a - b; }
static int mul(int a, int b) { return a * b; }

struct command {
  const char *_Static name;
  binop fn;
};

static const struct command commands[] = {
  {"add", add},
  {"sub", sub},
  {"mul", mul},
};

static int run(const char *name, int a, int b, int *out) {
  for (size_t i = 0; i < sizeof commands / sizeof commands[0]; i++)
    if (strcmp(commands[i].name, name) == 0) {
      *out = commands[i].fn(a, b);
      return 1;
    }
  return 0;
}

int main(void) {
  int r = 0, x = 0, h;
  if (run("mul", 6, 7, &x))
    r += x;
  if (run("sub", 10, 4, &x))
    r += x;
  h = run("div", 1, 1, &x);
  printf("%d\n", r);
  return r == 48 && !h ? 0 : 1;
}
