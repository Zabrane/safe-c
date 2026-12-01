#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
_Atomic int hits;
static void h(int s) { hits++; }
int main(void) { signal(SIGUSR1, h); raise(SIGUSR1); return hits != 1; }
