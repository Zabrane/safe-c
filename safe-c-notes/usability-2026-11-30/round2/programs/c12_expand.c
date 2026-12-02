/* Expand $NAME and ${NAME} from a small table into a fixed buffer. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

struct var { const char *_Static name; const char *_Static value; };

static const struct var vars[] = {
    {"HOME", "/home/ada"},
    {"USER", "ada"},
    {"SHELL", "/bin/sh"},
};

static const char *lookup(const char *__counted_by(len) name, size_t len) {
  for (size_t i = 0; i < sizeof vars / sizeof vars[0]; i++)
    if (strlen(vars[i].name) == len && memcmp(__null_terminated_to_indexable(vars[i].name), name, len) == 0)
      return vars[i].value;
  return "";
}

static size_t expand(const char *in, char *__counted_by(outsz) out, size_t outsz) {
  size_t o = 0;
  while (*in && o + 1 < outsz) {
    if (*in != '$') {
      out[o++] = *in++;
      continue;
    }
    in++;
    int braces = *in == '{';
    if (braces)
      in++;
    const char *name = in;
    while (isalnum((unsigned char)*in) || *in == '_')
      in++;
    const char *val = lookup(__null_terminated_to_indexable(name), (size_t)(in - name));
    if (braces && *in == '}')
      in++;
    while (*val && o + 1 < outsz)
      out[o++] = *val++;
  }
  out[o] = '\0';
  return o;
}

int main(void) {
  char buf[128];
  expand("user=$USER home=${HOME}/bin sh=$SHELL none=[$NOPE]", buf, sizeof buf);
  puts(buf);
  if (strcmp(buf, "user=ada home=/home/ada/bin sh=/bin/sh none=[]") != 0)
    return 1;
  char tiny[8];
  size_t n = expand("$HOME$HOME", tiny, sizeof tiny);
  return n == 7 && strcmp(tiny, "/home/a") == 0 ? 0 : 1;
}
