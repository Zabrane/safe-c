/* qsort with a comparator over structs. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct person {
  char name[16];
  int age;
};

_Trusted static int by_age(const void *a, const void *b) {
  const struct person *__single x, *__single y;
  __unsafe {
    x = a;
    y = b;
  }
  return (x->age > y->age) - (x->age < y->age);
}

_Trusted static int by_name(const void *a, const void *b) {
  const struct person *__single x, *__single y;
  __unsafe {
    x = a;
    y = b;
  }
  return strcmp(x->name, y->name);
}

int main(void) {
  struct person people[] = {{"dave", 41}, {"alice", 30}, {"carol", 25}, {"bob", 35}};
  size_t n = sizeof people / sizeof people[0];
  qsort(people, n, sizeof people[0], by_age);
  int ok = strcmp(people[0].name, "carol") == 0 && people[3].age == 41;
  qsort(people, n, sizeof people[0], by_name);
  ok = ok && strcmp(people[0].name, "alice") == 0 && strcmp(people[3].name, "dave") == 0;
  for (size_t i = 0; i < n; i++)
    printf("%s %d\n", people[i].name, people[i].age);
  return ok ? 0 : 1;
}
