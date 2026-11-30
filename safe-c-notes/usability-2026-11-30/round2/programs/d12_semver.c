/* Parse and compare semantic versions: "1.2.3-rc.1". */
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct semver { int major, minor, patch; char pre[16]; };

/* Reads digits at p into *out; returns where they end, or NULL. */
static const char *_Nullable parse_num(const char *p, int *out) {
  long v = 0;
  if (!isdigit((unsigned char)*p))
    return NULL;
  for (; isdigit((unsigned char)*p); p++) {
    v = v * 10 + (*p - '0');
    if (v > 99999)
      return NULL;
  }
  *out = (int)v;
  return p;
}

static int semver_parse(const char *s, struct semver *v) {
  v->pre[0] = '\0';
  if (*s == 'v')
    s++;
  const char *__null_terminated _Nullable p = parse_num(s, &v->major);
  if (!p || *p != '.')
    return 0;
  p = parse_num(p + 1, &v->minor);
  if (!p || *p != '.')
    return 0;
  p = parse_num(p + 1, &v->patch);
  if (!p)
    return 0;
  if (*p == '-') {
    p++;
    size_t n = strlen(p);
    if (n == 0 || n >= sizeof v->pre)
      return 0;
    memcpy(v->pre, __null_terminated_to_indexable(p), n);
    v->pre[n] = '\0';
    return 1;
  }
  return *p == '\0';
}

static int semver_cmp(const struct semver *a, const struct semver *b) {
  if (a->major != b->major) return a->major < b->major ? -1 : 1;
  if (a->minor != b->minor) return a->minor < b->minor ? -1 : 1;
  if (a->patch != b->patch) return a->patch < b->patch ? -1 : 1;
  /* a version with a pre-release tag comes before the one without */
  if (!a->pre[0] || !b->pre[0])
    return (a->pre[0] == 0) - (b->pre[0] == 0);
  int c = strcmp(a->pre, b->pre);
  return (c > 0) - (c < 0);
}

_Trusted static int by_version(const void *a, const void *b) {
  const struct semver *__single x, *__single y;
  __unsafe {
    x = a;
    y = b;
  }
  return semver_cmp(x, y);
}

int main(void) {
  static const char *const inputs[] = {"1.10.0", "v1.2.3", "1.2.3-rc.1", "0.9.12", "1.2.3-beta", "2.0.0"};
  struct semver v[6];
  for (int i = 0; i < 6; i++)
    if (!semver_parse(inputs[i], &v[i]))
      return 1;
  qsort(v, 6, sizeof v[0], by_version);
  for (int i = 0; i < 6; i++)
    printf("%d.%d.%d%s%s\n", v[i].major, v[i].minor, v[i].patch, v[i].pre[0] ? "-" : "", v[i].pre);
  struct semver bad;
  if (semver_parse("1.2", &bad) || semver_parse("1.2.x", &bad) || semver_parse("1.2.3-", &bad))
    return 1;
  return v[0].minor == 9 && strcmp(v[1].pre, "beta") == 0 && strcmp(v[2].pre, "rc.1") == 0 &&
         v[3].pre[0] == 0 && v[4].minor == 10 && v[5].major == 2 ? 0 : 1;
}
