/* Parse a list of numbers out of a line with strtol and its end pointer. */
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>

static int parse_all(char *__null_terminated line _Noescape, long *__counted_by(max) out, int max) {
  int n = 0;
  char *__null_terminated p = line;
  while (n < max) {
    char *__null_terminated end;
    errno = 0;
    long v = strtol(p, &end, 10);
    if (end == p)
      break;
    if (errno == ERANGE)
      return -1;
    out[n++] = v;
    p = end;
    if (*p == ',')
      p++;
  }
  return n;
}

int main(void) {
  char line[] = "10, 20,30 ,  -5, 7";
  long v[8];
  int n = parse_all(line, v, 8);
  long sum = 0;
  for (int i = 0; i < n; i++)
    sum += v[i];
  printf("%d %ld\n", n, sum);
  return n == 3 && sum == 60 ? 0 : 1;
}
