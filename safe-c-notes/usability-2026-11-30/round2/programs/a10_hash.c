/* A chained hash table that owns its keys and nodes: insert, replace, remove, walk, free. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct item {
  char *_Owned _Nullable __null_terminated key;
  int value;
  struct item *_Owned _Nullable next;
};

#define NBUCKETS 8
struct table { struct item *_Owned _Nullable bucket[NBUCKETS]; int count; };

static unsigned hash(const char *s) {
  unsigned h = 5381;
  for (; *s; s++)
    h = h * 33 + (unsigned char)*s;
  return h % NBUCKETS;
}

static int table_set(struct table *t, const char *key, int value) {
  unsigned b = hash(key);
  for (struct item *_Nullable it = t->bucket[b]; it; it = it->next) {
    if (it->key && strcmp(it->key, key) == 0) {
      it->value = value;
      return 1;
    }
  }
  struct item *_Owned _Nullable it = calloc(1, sizeof *it);
  if (!it)
    return 0;
  it->key = strdup(key);
  if (!it->key) {
    free(it);
    return 0;
  }
  it->value = value;
  it->next = _Take(t->bucket[b]);
  t->bucket[b] = it;
  t->count++;
  return 1;
}

static int table_get(const struct table *t, const char *key, int *out) {
  for (const struct item *_Nullable it = t->bucket[hash(key)]; it; it = it->next) {
    if (it->key && strcmp(it->key, key) == 0) {
      *out = it->value;
      return 1;
    }
  }
  return 0;
}

static int table_remove(struct table *t, const char *key) {
  unsigned b = hash(key);
  struct item *_Owned _Nullable dead = NULL;
  struct item *_Nullable first = t->bucket[b];
  if (!first)
    return 0;
  if (first->key && strcmp(first->key, key) == 0) {
    dead = _Take(t->bucket[b]);
    if (!dead)
      return 0;
    t->bucket[b] = _Take(dead->next);
  } else {
    for (struct item *_Nullable p = first; p && p->next; p = p->next) {
      if (p->next->key && strcmp(p->next->key, key) == 0) {
        dead = _Take(p->next);
        if (!dead)
          return 0;
        p->next = _Take(dead->next);
        break;
      }
    }
  }
  if (!dead)
    return 0;
  free(_Take(dead->key));
  free(dead);
  t->count--;
  return 1;
}

static void table_free(struct table *_Empties t) {
  for (int b = 0; b < NBUCKETS; b++) {
    struct item *_Owned _Nullable it = _Take(t->bucket[b]);
    while (it) {
      struct item *_Owned _Nullable next = _Take(it->next);
      free(_Take(it->key));
      free(it);
      it = next;
    }
  }
  t->count = 0;
}

int main(void) {
  static const char *const keys[] = {"apple", "banana", "cherry", "date", "elderberry", "fig",
                                     "grape", "honeydew", "kiwi", "lemon", "mango", "nectarine"};
  struct table t = {0};
  int ok = 1, v = 0;
  for (int i = 0; i < 12; i++)
    ok = ok && table_set(&t, keys[i], i * 10);
  ok = ok && table_set(&t, "fig", 555) && t.count == 12;
  ok = ok && table_get(&t, "fig", &v) && v == 555;
  ok = ok && table_remove(&t, "banana") && table_remove(&t, "mango") && !table_remove(&t, "banana");
  ok = ok && !table_get(&t, "mango", &v) && table_get(&t, "lemon", &v) && v == 90 && t.count == 10;
  long sum = 0;
  for (int b = 0; b < NBUCKETS; b++)
    for (const struct item *_Nullable it = t.bucket[b]; it; it = it->next)
      sum += it->value;
  printf("count=%d sum=%ld\n", t.count, sum);
  ok = ok && sum == 0 + 20 + 30 + 40 + 555 + 60 + 70 + 80 + 90 + 110;
  table_free(&t);
  return ok ? 0 : 1;
}
