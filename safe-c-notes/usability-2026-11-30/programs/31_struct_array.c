/* A sorted array of structs: insert in order and remove, with memmove. */
#include <stdio.h>
#include <string.h>

struct item {
  int id;
  double weight;
};

#define MAX 8
struct table {
  struct item items[MAX];
  size_t n;
};

static int insert(struct table *t, struct item it) {
  if (t->n == MAX)
    return 0;
  size_t at = 0;
  while (at < t->n && t->items[at].id < it.id)
    at++;
  memmove(&t->items[at + 1], &t->items[at], (t->n - at) * sizeof t->items[0]);
  t->items[at] = it;
  t->n++;
  return 1;
}

static int remove_id(struct table *t, int id) {
  for (size_t i = 0; i < t->n; i++)
    if (t->items[i].id == id) {
      memmove(&t->items[i], &t->items[i + 1], (t->n - i - 1) * sizeof t->items[0]);
      t->n--;
      return 1;
    }
  return 0;
}

int main(void) {
  struct table t = {0};
  int ids[] = {5, 1, 9, 3, 7};
  for (int i = 0; i < 5; i++)
    insert(&t, (struct item){ids[i], ids[i] * 1.5});
  remove_id(&t, 1);
  remove_id(&t, 9);
  int ok = t.n == 3 && t.items[0].id == 3 && t.items[1].id == 5 && t.items[2].id == 7;
  for (size_t i = 0; i < t.n; i++)
    printf("%d %g\n", t.items[i].id, t.items[i].weight);
  return ok ? 0 : 1;
}
