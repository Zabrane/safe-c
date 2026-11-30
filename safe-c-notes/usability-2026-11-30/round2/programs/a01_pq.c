/* A priority queue (binary heap) of owned job records. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct job { int priority; char name[16]; };

struct pq {
  size_t cap;
  struct job *_Owned _Nullable *_Owned _Nullable __counted_by(cap) items;
  size_t len;
};

static struct job *_Owned _Nullable job_new(int priority, const char *name) {
  struct job *_Owned _Nullable j = malloc(sizeof *j);
  if (!j)
    return NULL;
  j->priority = priority;
  snprintf(j->name, sizeof j->name, "%s", name);
  return j;
}

static void swap(struct pq *q, size_t a, size_t b) {
  if (!q->items)
    return;
  struct job *_Owned _Nullable t = _Take(q->items[a]);
  q->items[a] = _Take(q->items[b]);
  q->items[b] = t;
}

static int prio(const struct pq *q, size_t i) {
  if (!q->items)
    return 0;
  const struct job *_Nullable j = q->items[i];
  return j ? j->priority : 0;
}

/* Takes j: it is in the queue, or freed if there is no room. */
static int pq_push(struct pq *q, struct job *_Owned j) {
  if (!q->items || q->len == q->cap) {
    free(j);
    return 0;
  }
  size_t i = q->len++;
  q->items[i] = j;
  while (i > 0 && prio(q, (i - 1) / 2) > prio(q, i)) {
    swap(q, i, (i - 1) / 2);
    i = (i - 1) / 2;
  }
  return 1;
}

static struct job *_Owned _Nullable pq_pop(struct pq *q) {
  if (!q->items || q->len == 0)
    return NULL;
  struct job *_Owned _Nullable top = _Take(q->items[0]);
  q->len--;
  if (q->len > 0) {
    q->items[0] = _Take(q->items[q->len]);
    size_t i = 0;
    for (;;) {
      size_t l = 2 * i + 1, r = l + 1, m = i;
      if (l < q->len && prio(q, l) < prio(q, m)) m = l;
      if (r < q->len && prio(q, r) < prio(q, m)) m = r;
      if (m == i)
        break;
      swap(q, i, m);
      i = m;
    }
  }
  return top;
}

static void pq_free(struct pq *_Empties q) {
  for (size_t i = 0; q->items && i < q->len; i++)
    free(_Take(q->items[i]));
  free(_Take(q->items));
  q->len = 0;
}

int main(void) {
  static const struct { int p; const char *_Static name; } in[] = {
      {5, "mow"}, {1, "wake"}, {9, "sleep"}, {3, "eat"}, {2, "coffee"}, {7, "work"},
  };
  struct pq q = {0};
  q.items = calloc(8, sizeof *q.items);
  q.cap = 8;
  if (!q.items)
    return 1;
  for (size_t i = 0; i < sizeof in / sizeof in[0]; i++) {
    struct job *_Owned _Nullable j = job_new(in[i].p, in[i].name);
    if (!j || !pq_push(&q, j)) {
      pq_free(&q);
      return 1;
    }
  }
  int last = 0, ok = 1;
  for (int n = 0; n < 4; n++) {
    struct job *_Owned _Nullable j = pq_pop(&q);
    if (!j) {
      ok = 0;
      break;
    }
    printf("%d %s\n", j->priority, j->name);
    if (j->priority < last)
      ok = 0;
    last = j->priority;
    free(j);
  }
  ok = ok && last == 5 && q.len == 2;
  pq_free(&q);
  return ok ? 0 : 1;
}
