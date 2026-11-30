/* A tiny LRU cache: fixed slots, a use counter, evict the oldest. */
#include <stdio.h>
#include <string.h>

#define SLOTS 3
struct entry {
  char key[16];
  int value;
  unsigned long used; /* 0: empty */
};

struct cache {
  struct entry e[SLOTS];
  unsigned long clock;
  int evictions;
};

static struct entry *_Nullable cache_find(struct cache *c, const char *key) {
  for (int i = 0; i < SLOTS; i++)
    if (c->e[i].used && strcmp(c->e[i].key, key) == 0)
      return &c->e[i];
  return NULL;
}

static int cache_get(struct cache *c, const char *key, int *out) {
  struct entry *_Nullable e = cache_find(c, key);
  if (!e)
    return 0;
  e->used = ++c->clock;
  *out = e->value;
  return 1;
}

static void cache_put(struct cache *c, const char *key, int value) {
  struct entry *_Nullable e = cache_find(c, key);
  if (!e) {
    e = &c->e[0];
    for (int i = 1; i < SLOTS; i++)
      if (c->e[i].used < e->used)
        e = &c->e[i];
    if (e->used)
      c->evictions++;
    strlcpy(e->key, key, sizeof e->key);
  }
  e->value = value;
  e->used = ++c->clock;
}

int main(void) {
  struct cache c = {0};
  int v = 0, hits = 0;
  cache_put(&c, "a", 1);
  cache_put(&c, "b", 2);
  cache_put(&c, "c", 3);
  hits += cache_get(&c, "a", &v);
  cache_put(&c, "d", 4); /* evicts b */
  hits += cache_get(&c, "b", &v);
  hits += cache_get(&c, "c", &v);
  hits += cache_get(&c, "d", &v);
  printf("%d %d %d\n", hits, c.evictions, v);
  return hits == 3 && c.evictions == 1 && v == 4 ? 0 : 1;
}
