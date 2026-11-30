/* Topological sort (Kahn) of build targets: edges and the work list are growing arrays. */
#include <stdio.h>
#include <string.h>

struct edge { int from, to; };
#define VEC_NAME edges
#define VEC_TYPE struct edge
#include "vec.h"
#define VEC_NAME ints
#define VEC_TYPE int
#include "vec.h"

#define NTARGETS 6
static const char *const names[NTARGETS] = {"app", "libnet", "libcore", "tests", "docs", "gen"};

static int add_dep(struct edges *e, int target, int needs) {
  struct edge x = {needs, target};
  return edges_add(e, x);
}

/* Fills order with a valid build order; returns how many targets it placed. */
static int toposort(const struct edges *e, struct ints *order) {
  int indegree[NTARGETS] = {0};
  struct ints ready = {0};
  int placed = 0;
  for (size_t i = 0; i < e->len; i++) {
    struct edge x;
    if (edges_get(e, i, &x))
      indegree[x.to]++;
  }
  for (int t = NTARGETS - 1; t >= 0; t--)
    if (indegree[t] == 0 && !ints_add(&ready, t))
      goto out;
  int t;
  while (ints_pop(&ready, &t)) {
    if (!ints_add(order, t))
      goto out;
    placed++;
    for (size_t i = 0; i < e->len; i++) {
      struct edge x;
      if (edges_get(e, i, &x) && x.from == t && --indegree[x.to] == 0)
        if (!ints_add(&ready, x.to))
          goto out;
    }
  }
out:
  ints_free(&ready);
  return placed;
}

int main(void) {
  struct edges e = {0};
  struct ints order = {0};
  int ok = add_dep(&e, 0, 1) && add_dep(&e, 0, 2) && add_dep(&e, 1, 2) && add_dep(&e, 3, 0) &&
           add_dep(&e, 2, 5) && add_dep(&e, 4, 5);
  int placed = ok ? toposort(&e, &order) : 0;
  int position[NTARGETS] = {0};
  for (size_t i = 0; i < order.len; i++) {
    int t;
    if (ints_get(&order, i, &t)) {
      printf("%s ", names[t]);
      position[t] = (int)i;
    }
  }
  printf("\n");
  ok = ok && placed == NTARGETS;
  for (size_t i = 0; ok && i < e.len; i++) {
    struct edge x;
    if (edges_get(&e, i, &x) && position[x.from] >= position[x.to])
      ok = 0;
  }
  /* a cycle leaves targets unplaced */
  struct ints order2 = {0};
  ok = ok && add_dep(&e, 5, 0) && toposort(&e, &order2) < NTARGETS;
  ints_free(&order2);
  ints_free(&order);
  edges_free(&e);
  return ok ? 0 : 1;
}
