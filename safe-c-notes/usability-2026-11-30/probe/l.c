#include <stdio.h>
int main(void) {
  const char *names[] = {"red", "green", "blue"};
  for (int i = 0; i < 3; i++)
    puts(names[i]);
  return 0;
}
