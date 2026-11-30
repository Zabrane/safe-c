/* File-scope state: an id counter, a table of settings, a lookup. */
#include <stdio.h>
#include <string.h>

static _Thread_local int next_id = 1;

struct setting {
  char name[16];
  int value;
};

static _Thread_local struct setting settings[8];
static _Thread_local int n_settings;

static int new_id(void) { return next_id++; }

static int set(const char *name, int value) {
  for (int i = 0; i < n_settings; i++)
    if (strcmp(settings[i].name, name) == 0) {
      settings[i].value = value;
      return 1;
    }
  if (n_settings == 8)
    return 0;
  strlcpy(settings[n_settings].name, name, sizeof settings[n_settings].name);
  settings[n_settings].value = value;
  n_settings++;
  return 1;
}

static int get(const char *name, int fallback) {
  for (int i = 0; i < n_settings; i++)
    if (strcmp(settings[i].name, name) == 0)
      return settings[i].value;
  return fallback;
}

int main(void) {
  int a = new_id(), b = new_id();
  set("width", 80);
  set("height", 24);
  set("width", 132);
  printf("%d %d %d %d %d\n", a, b, get("width", 0), get("height", 0), get("depth", -1));
  return a == 1 && b == 2 && get("width", 0) == 132 && get("depth", -1) == -1 && n_settings == 2 ? 0 : 1;
}
