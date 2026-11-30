/* Write numbers to a file, read them back line by line, sum them. */
#include <stdio.h>
#include <stdlib.h>

int main(void) {
  const char *path = "usability_13.tmp";
  FILE *_Owned _Nullable f = fopen(path, "w");
  if (!f)
    return 1;
  for (int i = 1; i <= 20; i++)
    fprintf(f, "%d\n", i);
  fclose(f);

  f = fopen(path, "r");
  if (!f)
    return 1;
  char line[64];
  long sum = 0;
  while (fgets(line, sizeof line, f))
    sum += strtol(line, NULL, 10);
  fclose(f);
  remove(path);
  printf("%ld\n", sum);
  return sum == 210 ? 0 : 1;
}
