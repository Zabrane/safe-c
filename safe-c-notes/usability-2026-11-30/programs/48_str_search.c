/* Searching strings with strchr, strrchr and strstr. */
#include <stdio.h>
#include <string.h>

static int count_occurrences(const char *hay, const char *needle) {
  int n = 0;
  size_t step = strlen(needle);
  if (step == 0)
    return 0;
  const char *_Nullable __null_terminated p = strstr(hay, needle);
  while (p) {
    n++;
    for (size_t i = 0; i < step; i++)
      p++;
    p = strstr(p, needle);
  }
  return n;
}

static const char *extension(const char *path) {
  const char *dot = strrchr(path, '.');
  const char *slash = strrchr(path, '/');
  if (!dot || (slash && dot < slash))
    return "";
  return dot + 1;
}

int main(void) {
  const char *__null_terminated text = "abracadabra abracadabra";
  int n = count_occurrences(text, "abra");
  const char *ext = extension("/home/user.name/archive.tar.gz");
  const char *none = extension("/home/user.name/README");
  const char *eq = strchr("key=value", '=');
  printf("%d %s [%s] %s\n", n, ext, none, eq ? eq + 1 : "?");
  return n == 4 && strcmp(ext, "gz") == 0 && none[0] == '\0' && eq && strcmp(eq + 1, "value") == 0 ? 0 : 1;
}
