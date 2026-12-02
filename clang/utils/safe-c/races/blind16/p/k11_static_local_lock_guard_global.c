#include <stdlib.h>
struct job;
#define THREAD_NAME workers0
#define THREAD_JOB int
#include "thread.h"
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
struct box { struct mutex m; int v _Guarded_by(m); };
struct job { struct box *_Owned _Nullable b; int k; };
#define THREAD_NAME workers
#define THREAD_JOB struct job
#include "thread.h"
static int work(struct job *_Owned j);
static struct mutex *_Static lk(void);

static int work(struct job *_Owned j) { free(j); return 0; }
int main(void) { return 0; }
