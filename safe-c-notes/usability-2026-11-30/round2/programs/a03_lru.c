/* An LRU cache of owned values: a singly linked list, most recent first. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct entry {
  int key;
  char *_Owned _Nullable __null_terminated value;
  struct entry *_Owned _Nullable next;
};

struct lru { struct entry *_Owned _Nullable head; int count, capacity; };

static void entry_free(struct entry *_Owned _Nullable e) {
  while (e) {
    struct entry *_Owned _Nullable next = _Take(e->next);
    free(_Take(e->value));
    free(e);
    e = next;
  }
}

/* Unlinks the entry with this key and returns it, or NULL. */
static struct entry *_Owned _Nullable lru_unlink(struct lru *c, int key) {
  if (!c->head)
    return NULL;
  if (c->head->key == key) {
    struct entry *_Owned _Nullable e = _Take(c->head);
    if (!e)
      return NULL;
    c->head = _Take(e->next);
    c->count--;
    return e;
  }
  for (struct entry *_Nullable p = c->head; p && p->next; p = p->next) {
    if (p->next->key == key) {
      struct entry *_Owned _Nullable e = _Take(p->next);
      if (!e)
        return NULL;
      p->next = _Take(e->next);
      c->count--;
      return e;
    }
  }
  return NULL;
}

static void lru_drop_last(struct lru *c) {
  if (!c->head)
    return;
  if (!c->head->next) {
    entry_free(_Take(c->head));
    c->count--;
    return;
  }
  struct entry *_Nullable p = c->head;
  while (p && p->next && p->next->next)
    p = p->next;
  if (p)
    entry_free(_Take(p->next));
  c->count--;
}

static void lru_push_front(struct lru *c, struct entry *_Owned e) {
  entry_free(_Take(e->next));
  e->next = _Take(c->head);
  c->head = e;
  c->count++;
}

/* Copies value in. */
static int lru_put(struct lru *c, int key, const char *value) {
  char *_Owned _Nullable __null_terminated copy = strdup(value);
  if (!copy)
    return 0;
  struct entry *_Owned _Nullable e = lru_unlink(c, key);
  if (!e) {
    e = calloc(1, sizeof *e);
    if (!e) {
      free(copy);
      return 0;
    }
    e->key = key;
    if (c->count == c->capacity)
      lru_drop_last(c);
  }
  free(_Take(e->value));
  e->value = copy;
  lru_push_front(c, e);
  return 1;
}

/* Copies the value into out and makes the entry the most recent. */
static int lru_get(struct lru *c, int key, char *__counted_by(n) out, size_t n) {
  struct entry *_Owned _Nullable e = lru_unlink(c, key);
  if (!e)
    return 0;
  snprintf(out, n, "%s", e->value ? e->value : "");
  lru_push_front(c, e);
  return 1;
}

int main(void) {
  struct lru c = {NULL, 0, 3};
  char buf[16];
  int ok = lru_put(&c, 1, "one") && lru_put(&c, 2, "two") && lru_put(&c, 3, "three");
  ok = ok && lru_get(&c, 1, buf, sizeof buf) && strcmp(buf, "one") == 0;
  ok = ok && lru_put(&c, 4, "four");      /* evicts 2 */
  ok = ok && !lru_get(&c, 2, buf, sizeof buf);
  ok = ok && lru_put(&c, 3, "THREE");     /* replaces */
  ok = ok && lru_get(&c, 3, buf, sizeof buf) && strcmp(buf, "THREE") == 0;
  ok = ok && lru_put(&c, 5, "five");      /* evicts 1 */
  ok = ok && !lru_get(&c, 1, buf, sizeof buf) && c.count == 3;
  for (const struct entry *_Nullable e = c.head; e; e = e->next)
    printf("%d=%s ", e->key, e->value ? e->value : "");
  printf("\n");
  entry_free(_Take(c.head));
  return ok ? 0 : 1;
}
