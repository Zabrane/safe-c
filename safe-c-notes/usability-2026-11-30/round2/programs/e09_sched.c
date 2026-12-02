/* A cooperative scheduler: a static table of tasks, each a function and a context pointer. */
#include <stdint.h>
#include <stdio.h>

typedef void (*task_fn)(void *_Unchecked ctx, uint32_t now);

struct task {
  task_fn run;
  void *_Unchecked ctx;
  uint32_t period;
  uint32_t next_due;
};

#define MAX_TASKS 4
struct sched { struct task tasks[MAX_TASKS]; int ntasks; };

static int sched_add(struct sched *s, task_fn run, void *_Unchecked ctx, uint32_t period) {
  if (s->ntasks == MAX_TASKS)
    return -1;
  s->tasks[s->ntasks].run = run;
  s->tasks[s->ntasks].ctx = ctx;
  s->tasks[s->ntasks].period = period;
  s->tasks[s->ntasks].next_due = period;
  return s->ntasks++;
}

static void sched_tick(struct sched *s, uint32_t now) {
  for (int i = 0; i < s->ntasks; i++) {
    if (now >= s->tasks[i].next_due) {
      s->tasks[i].run(s->tasks[i].ctx, now);
      s->tasks[i].next_due += s->tasks[i].period;
    }
  }
}

struct blinker { int led; int toggles; };
struct sampler { uint32_t sum; int samples; };

_Trusted static void blink(void *_Unchecked ctx, uint32_t now) {
  struct blinker *__single b;
  __unsafe { b = ctx; }
  (void)now;
  b->led = !b->led;
  b->toggles++;
}

_Trusted static void sample(void *_Unchecked ctx, uint32_t now) {
  struct sampler *__single s;
  __unsafe { s = ctx; }
  s->sum += now;
  s->samples++;
}

int main(void) {
  struct blinker b = {0, 0};
  struct sampler sm = {0, 0};
  struct sched sc = {0};
  if (sched_add(&sc, blink, &b, 5) < 0 || sched_add(&sc, sample, &sm, 3) < 0)
    return 1;
  for (uint32_t now = 1; now <= 30; now++)
    sched_tick(&sc, now);
  printf("toggles=%d samples=%d sum=%u\n", b.toggles, sm.samples, sm.sum);
  return b.toggles == 6 && sm.samples == 10 && sm.sum == 165 ? 0 : 1;
}
