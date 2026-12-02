/* A logger object that owns an open file. */
#include <stdio.h>
#include <string.h>

struct logger {
  FILE *_Owned _Nullable f;
  int lines;
};

static int logger_open(struct logger *l, const char *path _Noescape) {
  FILE *_Owned _Nullable old = _Take(l->f);
  if (old)
    fclose(old);
  l->f = fopen(path, "w");
  l->lines = 0;
  return l->f != NULL;
}

static void logger_write(struct logger *l, const char *level, const char *msg) {
  if (!l->f)
    return;
  fprintf(l->f, "%d [%s] %s\n", l->lines + 1, level, msg);
  l->lines++;
}

static void logger_close(struct logger *_Empties l) {
  FILE *_Owned _Nullable old = _Take(l->f);
  if (old)
    fclose(old);
}

int main(void) {
  const char *path = "usability_61.tmp";
  struct logger log = {0};
  if (!logger_open(&log, path)) {
    logger_close(&log);
    return 1;
  }
  logger_write(&log, "info", "starting");
  logger_write(&log, "error", "disk full");
  int lines = log.lines;
  logger_close(&log);
  logger_write(&log, "info", "ignored after close");
  logger_close(&log); /* the write above could have reopened it, as far as the compiler knows */

  char got[64] = "";
  FILE *_Owned _Nullable f = fopen(path, "r");
  if (f) {
    while (fgets(got, sizeof got, f))
      ;
    fclose(f);
  }
  remove(path);
  printf("%d %s", lines, got);
  return lines == 2 && log.lines == 2 && strcmp(got, "2 [error] disk full\n") == 0 ? 0 : 1;
}
