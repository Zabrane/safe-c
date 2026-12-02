/* Path manipulation: basename, dirname, extension, join, normalize. */
#include <stdio.h>
#include <string.h>

static const char *path_base(const char *path) {
  const char *slash = strrchr(path, '/');
  if (slash)
    return slash + 1;
  return path;
}

static const char *path_ext(const char *path) {
  const char *base = path_base(path);
  const char *dot = strrchr(base, '.');
  if (dot && dot != base)
    return dot;
  return "";
}

static void path_dir(const char *path, char *__counted_by(n) out, size_t n) {
  const char *slash = strrchr(path, '/');
  if (!slash) {
    snprintf(out, n, ".");
  } else if (slash == path) {
    snprintf(out, n, "/");
  } else {
    snprintf(out, n, "%.*s", (int)(slash - path), path);
  }
}

static void path_join(char *__counted_by(n) out, size_t n, const char *a, const char *b) {
  size_t la = strlen(a);
  if (la > 0 && __null_terminated_to_indexable(a)[la - 1] == '/')
    snprintf(out, n, "%s%s", a, b);
  else
    snprintf(out, n, "%s/%s", a, b);
}

/* Removes "." and "..", and doubled slashes, in place. */
static void path_normalize(char *__counted_by(n) path, size_t n) {
  size_t starts[32], lens[32];
  int np = 0;
  size_t end = strnlen(path, n);
  int absolute = end > 0 && path[0] == '/';
  size_t i = 0;
  while (i < end) {
    while (i < end && path[i] == '/')
      i++;
    if (i == end)
      break;
    size_t start = i;
    while (i < end && path[i] != '/')
      i++;
    size_t len = i - start;
    if (len == 1 && path[start] == '.')
      continue;
    if (len == 2 && path[start] == '.' && path[start + 1] == '.') {
      if (np > 0)
        np--;
      continue;
    }
    if (np < 32) {
      starts[np] = start;
      lens[np] = len;
      np++;
    }
  }
  /* Parts only move left, so they can be copied in place. */
  size_t used = 0;
  if (absolute)
    used = 1;
  for (int k = 0; k < np; k++) {
    if (k > 0)
      path[used++] = '/';
    memmove(path + used, path + starts[k], lens[k]);
    used += lens[k];
  }
  if (used < n)
    path[used] = '\0';
}

int main(void) {
  char buf[256];
  printf("%s %s\n", path_base("/usr/local/lib/libfoo.so"), path_ext("/usr/local/lib/libfoo.so"));
  path_dir("/usr/local/lib/libfoo.so", buf, sizeof buf);
  puts(buf);
  if (strcmp(buf, "/usr/local/lib") != 0)
    return 1;
  path_join(buf, sizeof buf, "/etc/", "hosts");
  puts(buf);
  if (strcmp(buf, "/etc/hosts") != 0)
    return 1;
  char messy[256] = "/a/./b//c/../d/";
  path_normalize(messy, sizeof messy);
  puts(messy);
  if (strcmp(messy, "/a/b/d") != 0)
    return 1;
  return strcmp(path_ext(".bashrc"), "") == 0 ? 0 : 1;
}
