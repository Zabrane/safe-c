/* Several resources and one exit path: the goto cleanup idiom. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int copy_upper(const char *from _Noescape, const char *to _Noescape) {
  int result = -1;
  FILE *_Owned _Nullable in = NULL;
  FILE *_Owned _Nullable out = NULL;
  char *_Owned _Nullable buf = NULL;

  in = fopen(from, "r");
  if (!in)
    goto done;
  out = fopen(to, "w");
  if (!out)
    goto done;
  buf = malloc(256);
  if (!buf)
    goto done;
  result = 0;
  while (fgets(buf, 256, in)) {
    for (size_t i = 0; buf[i]; i++)
      if (buf[i] >= 'a' && buf[i] <= 'z')
        buf[i] -= 32;
    fputs(buf, out);
    result++;
  }

done:
  free(buf);
  if (out)
    fclose(out);
  if (in)
    fclose(in);
  return result;
}

int main(void) {
  const char *a = "usability_60a.tmp", *b = "usability_60b.tmp";
  FILE *_Owned _Nullable f = fopen(a, "w");
  if (!f)
    return 1;
  fputs("hello\nworld\n", f);
  fclose(f);
  int lines = copy_upper(a, b);
  int missing = copy_upper("usability_60_no_such_file", b);
  char got[32] = "";
  f = fopen(b, "r");
  if (f) {
    if (!fgets(got, sizeof got, f))
      got[0] = '\0';
    fclose(f);
  }
  remove(a);
  remove(b);
  printf("%d %d %s", lines, missing, got);
  return lines == 2 && missing == -1 && strcmp(got, "HELLO\n") == 0 ? 0 : 1;
}
