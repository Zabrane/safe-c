/* A hand-written open-addressing hash map from int to int. */
#include <stdio.h>
#include <stdlib.h>

struct slot {
  int used;
  int key;
  int value;
};

struct map {
  size_t cap;
  struct slot *_Owned _Nullable __counted_by(cap) slots;
  size_t len;
};

static int map_init(struct map *m, size_t cap) {
  struct slot *_Owned _Nullable s = calloc(cap, sizeof *s);
  if (!s)
    return 0;
  free(_Take(m->slots));
  _Set(m->slots, m->cap, s, cap);
  m->len = 0;
  return 1;
}

static size_t hash(int key, size_t cap) {
  return ((unsigned)key * 2654435761u) % cap;
}

static int map_put(struct map *m, int key, int value) {
  if (!m->slots || m->len + 1 >= m->cap)
    return 0;
  size_t i = hash(key, m->cap);
  while (m->slots[i].used && m->slots[i].key != key)
    i = (i + 1) % m->cap;
  if (!m->slots[i].used) {
    m->slots[i].used = 1;
    m->slots[i].key = key;
    m->len++;
  }
  m->slots[i].value = value;
  return 1;
}

static int *_Nullable map_get(struct map *m, int key) {
  if (!m->slots || m->cap == 0)
    return NULL;
  size_t i = hash(key, m->cap);
  while (m->slots[i].used) {
    if (m->slots[i].key == key)
      return &m->slots[i].value;
    i = (i + 1) % m->cap;
  }
  return NULL;
}

static void map_free(struct map *_Empties m) {
  free(_Take(m->slots));
  m->len = 0;
}

int main(void) {
  struct map m = {0};
  if (!map_init(&m, 64)) {
    map_free(&m);
    return 1;
  }
  for (int i = 0; i < 40; i++)
    map_put(&m, i * 7, i);
  map_put(&m, 14, 100);
  int *_Nullable a = map_get(&m, 14);
  int av = a ? *a : -1;
  int *_Nullable b = map_get(&m, 15);
  int missing = b == NULL;
  size_t len = m.len;
  map_free(&m);
  printf("%d %d %zu\n", av, missing, len);
  return av == 100 && missing && len == 40 ? 0 : 1;
}
