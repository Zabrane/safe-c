#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
static void h(int s) { char b[4] = "hi\n"; write(1, b, 3); }
int main(void) { signal(SIGUSR1, h); raise(SIGUSR1); return 0; }
