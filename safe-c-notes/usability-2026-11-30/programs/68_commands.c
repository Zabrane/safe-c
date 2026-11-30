/* A line-oriented command interpreter: "set k v", "add k v", "get k", parsed with sscanf. */
#include <stdio.h>
#include <string.h>

#define VARS 4
struct vars {
  char name[VARS][8];
  int value[VARS];
  int n;
};

static int *_Nullable var(struct vars *v, const char *name _Noescape, int create) {
  for (int i = 0; i < v->n; i++)
    if (strcmp(v->name[i], name) == 0)
      return &v->value[i];
  if (!create || v->n == VARS)
    return NULL;
  strlcpy(v->name[v->n], name, sizeof v->name[0]);
  v->value[v->n] = 0;
  return &v->value[v->n++];
}

/* 1 if the line ran; a "get" stores into *out. */
static int run(struct vars *v, const char *line, int *out) {
  char cmd[8], name[8];
  int n = 0;
  int fields = sscanf(line, "%7s %7s %d", cmd, name, &n);
  if (fields < 2)
    return 0;
  if (strcmp(cmd, "get") == 0) {
    int *_Nullable p = var(v, name, 0);
    if (!p)
      return 0;
    *out = *p;
    return 1;
  }
  if (fields != 3)
    return 0;
  int *_Nullable p = var(v, name, 1);
  if (!p)
    return 0;
  if (strcmp(cmd, "set") == 0)
    *p = n;
  else if (strcmp(cmd, "add") == 0)
    *p += n;
  else
    return 0;
  return 1;
}

int main(void) {
  static const char *const script[] = {"set x 5", "set y 7", "add x 10", "mul x 2", "get z", "get x"};
  struct vars v = {0};
  int ran = 0, result = 0;
  for (size_t i = 0; i < sizeof script / sizeof script[0]; i++)
    ran += run(&v, script[i], &result);
  printf("%d %d\n", ran, result);
  return ran == 4 && result == 15 ? 0 : 1;
}
