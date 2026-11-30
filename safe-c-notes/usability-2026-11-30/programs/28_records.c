/* Records that own a heap string each: make, find the oldest, free. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct person {
  char *_Owned _Nullable __null_terminated name;
  int age;
};

static int person_init(struct person *p, const char *name, int age) {
  free(_Take(p->name));
  p->name = strdup(name);
  p->age = age;
  return p->name != NULL;
}

static void person_free(struct person *_Empties p) {
  free(_Take(p->name));
}

static const struct person *oldest(const struct person *__counted_by(n) people, size_t n) {
  const struct person *best = &people[0];
  for (size_t i = 1; i < n; i++)
    if (people[i].age > best->age)
      best = &people[i];
  return best;
}

int main(void) {
  struct person people[3] = {0};
  int ok = person_init(&people[0], "ada", 36) && person_init(&people[1], "grace", 85) &&
           person_init(&people[2], "linus", 54);
  if (ok) {
    const struct person *p = oldest(people, 3);
    printf("%s %d\n", p->name ? p->name : "?", p->age);
    ok = p->age == 85 && p->name && strcmp(p->name, "grace") == 0;
  }
  for (int i = 0; i < 3; i++)
    person_free(&people[i]);
  return ok ? 0 : 1;
}
