/* Minimum spanning tree: sort the edges with qsort, join components with union-find. */
#include <stdio.h>
#include <stdlib.h>

struct edge { int a, b, weight; };

struct dsu { int parent[16]; int rank[16]; int n; };

static void dsu_init(struct dsu *d, int n) {
  d->n = n;
  for (int i = 0; i < n; i++) {
    d->parent[i] = i;
    d->rank[i] = 0;
  }
}

static int dsu_find(struct dsu *d, int x) {
  while (d->parent[x] != x) {
    d->parent[x] = d->parent[d->parent[x]];
    x = d->parent[x];
  }
  return x;
}

static int dsu_union(struct dsu *d, int a, int b) {
  a = dsu_find(d, a);
  b = dsu_find(d, b);
  if (a == b)
    return 0;
  if (d->rank[a] < d->rank[b]) {
    int t = a;
    a = b;
    b = t;
  }
  d->parent[b] = a;
  if (d->rank[a] == d->rank[b])
    d->rank[a]++;
  return 1;
}

_Trusted static int by_weight(const void *x, const void *y) {
  const struct edge *__single a, *__single b;
  __unsafe {
    a = x;
    b = y;
  }
  return (a->weight > b->weight) - (a->weight < b->weight);
}

static int mst(struct edge *__counted_by(n) edges, size_t n, int nodes, struct edge *__counted_by(nodes) out) {
  struct dsu d;
  int used = 0, total = 0;
  dsu_init(&d, nodes);
  qsort(edges, n, sizeof edges[0], by_weight);
  for (size_t i = 0; i < n && used < nodes - 1; i++) {
    if (dsu_union(&d, edges[i].a, edges[i].b)) {
      out[used++] = edges[i];
      total += edges[i].weight;
    }
  }
  return used == nodes - 1 ? total : -1;
}

int main(void) {
  struct edge edges[] = {
      {0, 1, 7}, {0, 3, 5}, {1, 2, 8}, {1, 3, 9}, {1, 4, 7}, {2, 4, 5},
      {3, 4, 15}, {3, 5, 6}, {4, 5, 8}, {4, 6, 9}, {5, 6, 11},
  };
  struct edge tree[7];
  int total = mst(edges, sizeof edges / sizeof edges[0], 7, tree);
  for (int i = 0; i < 6; i++)
    printf("%d-%d(%d) ", tree[i].a, tree[i].b, tree[i].weight);
  printf("total=%d\n", total);
  if (total != 39)
    return 1;
  struct edge two[] = {{0, 1, 1}};
  struct edge out3[3];
  return mst(two, 1, 3, out3) == -1 ? 0 : 1;
}
