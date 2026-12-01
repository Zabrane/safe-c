#include <stdlib.h>
#include <string.h>
#include <stdio.h>
struct job { int *_Owned _Nullable p; };
#define THREAD_NAME workers
#define THREAD_JOB struct job
#include "thread.h"
static int work(struct job *_Owned j) {
  int *_Nullable p = j->p;
  for (int i = 0; p && i < 200000; i++) p[0] += 1;
  free(_Take(j->p)); free(j);
  return 0;
}
struct j2 { int *_Owned _Nullable p; int r; struct workers *_Owned _Nullable hp; };
int main(void) {
  struct job *_Owned _Nullable j = calloc(1, sizeof *j);
  struct workers *_Owned _Nullable hh = calloc(1, sizeof *hh);
  if (!j || !hh) return 1;
  j->p = calloc(1, sizeof(int));
  workers_spawn(hh, work, j);
  workers_spawn(hh, work, calloc(1, sizeof(struct job)));
  workers_join(hh);
  free(hh);
  return 0;
}
