/* Subcommand dispatch: "tool add 2 3", "tool echo a b", through a table. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_ARGS 8
struct args { int argc; const char *_Static argv[MAX_ARGS]; };

/* The command is argv[first]; its own arguments follow. */
typedef int (*cmd_fn)(const struct args *a, int first);

static int cmd_add(const struct args *a, int first) {
  long sum = 0;
  for (int i = first + 1; i < a->argc; i++)
    sum += strtol(a->argv[i], NULL, 10);
  printf("%ld\n", sum);
  return (int)sum;
}

static int cmd_echo(const struct args *a, int first) {
  for (int i = first + 1; i < a->argc; i++)
    printf("%s%s", i > first + 1 ? " " : "", a->argv[i]);
  printf("\n");
  return a->argc - first - 1;
}

static int cmd_help(const struct args *a, int first);

static const struct command {
  const char *_Static name;
  cmd_fn run;
  const char *_Static help;
} commands[] = {
    {"add", cmd_add, "sum the numbers"},
    {"echo", cmd_echo, "print the words"},
    {"help", cmd_help, "list commands"},
};
#define NCOMMANDS (sizeof commands / sizeof commands[0])

static int cmd_help(const struct args *a, int first) {
  (void)a;
  (void)first;
  for (size_t i = 0; i < NCOMMANDS; i++)
    printf("%-6s %s\n", commands[i].name, commands[i].help);
  return 0;
}

static int dispatch(const struct args *a) {
  if (a->argc < 2)
    return -1;
  for (size_t i = 0; i < NCOMMANDS; i++)
    if (strcmp(a->argv[1], commands[i].name) == 0)
      return commands[i].run(a, 1);
  return -1;
}

int main(void) {
  struct args a1 = {5, {"tool", "add", "2", "3", "37"}};
  struct args a2 = {4, {"tool", "echo", "hello", "world"}};
  struct args a3 = {2, {"tool", "help"}};
  struct args a4 = {2, {"tool", "nope"}};
  if (dispatch(&a1) != 42)
    return 1;
  if (dispatch(&a2) != 2)
    return 1;
  if (dispatch(&a3) != 0)
    return 1;
  return dispatch(&a4) == -1 ? 0 : 1;
}
