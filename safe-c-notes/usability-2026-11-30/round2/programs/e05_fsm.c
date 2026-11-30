/* A door controller as a table-driven state machine with action functions. */
#include <stdio.h>

enum state { CLOSED, OPENING, OPEN, CLOSING, NSTATES };
enum event { EV_BUTTON, EV_LIMIT, EV_OBSTACLE, NEVENTS };

struct door { enum state state; int motor; int reversals; };

typedef void (*action_fn)(struct door *d);

static void motor_up(struct door *d) { d->motor = 1; }
static void motor_down(struct door *d) { d->motor = -1; }
static void motor_stop(struct door *d) { d->motor = 0; }
static void reverse(struct door *d) { d->motor = 1; d->reversals++; }

struct transition { enum state next; action_fn action; };

static const struct transition table[NSTATES][NEVENTS] = {
    [CLOSED]  = {[EV_BUTTON] = {OPENING, motor_up},   [EV_LIMIT] = {CLOSED, NULL},        [EV_OBSTACLE] = {CLOSED, NULL}},
    [OPENING] = {[EV_BUTTON] = {CLOSING, motor_down}, [EV_LIMIT] = {OPEN, motor_stop},    [EV_OBSTACLE] = {OPENING, NULL}},
    [OPEN]    = {[EV_BUTTON] = {CLOSING, motor_down}, [EV_LIMIT] = {OPEN, NULL},          [EV_OBSTACLE] = {OPEN, NULL}},
    [CLOSING] = {[EV_BUTTON] = {OPENING, motor_up},   [EV_LIMIT] = {CLOSED, motor_stop},  [EV_OBSTACLE] = {OPENING, reverse}},
};

static const char *const state_names[NSTATES] = {"CLOSED", "OPENING", "OPEN", "CLOSING"};

static void step(struct door *d, enum event ev) {
  const struct transition *t = &table[d->state][ev];
  if (t->action)
    t->action(d);
  d->state = t->next;
}

int main(void) {
  static const enum event script[] = {EV_BUTTON, EV_LIMIT, EV_BUTTON, EV_OBSTACLE, EV_LIMIT, EV_BUTTON, EV_LIMIT};
  struct door d = {CLOSED, 0, 0};
  for (size_t i = 0; i < sizeof script / sizeof script[0]; i++) {
    step(&d, script[i]);
    printf("%s motor=%d\n", state_names[d.state], d.motor);
  }
  return d.state == CLOSED && d.motor == 0 && d.reversals == 1 ? 0 : 1;
}
