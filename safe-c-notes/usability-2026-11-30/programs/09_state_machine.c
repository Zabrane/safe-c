/* A table-driven state machine: a turnstile. */
#include <stdio.h>

enum state { LOCKED, UNLOCKED, N_STATES };
enum event { COIN, PUSH, N_EVENTS };

static const enum state table[N_STATES][N_EVENTS] = {
  [LOCKED] = {[COIN] = UNLOCKED, [PUSH] = LOCKED},
  [UNLOCKED] = {[COIN] = UNLOCKED, [PUSH] = LOCKED},
};

static const char *const names[N_STATES] = {"locked", "unlocked"};

int main(void) {
  enum event input[] = {PUSH, COIN, COIN, PUSH, PUSH, COIN};
  enum state s = LOCKED;
  int passes = 0;
  for (size_t i = 0; i < sizeof input / sizeof input[0]; i++) {
    enum state n = table[s][input[i]];
    if (s == UNLOCKED && input[i] == PUSH)
      passes++;
    printf("%s -> %s\n", names[s], names[n]);
    s = n;
  }
  return s == UNLOCKED && passes == 1 ? 0 : 1;
}
