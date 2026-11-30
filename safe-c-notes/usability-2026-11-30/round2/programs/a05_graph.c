/* A directed graph whose nodes are pool.h handles: build, remove a node, and walk depth first. */
#include <stdio.h>
#include "pool.h"

#define MAX_EDGES 4

/* A node cannot name gnode_id: POOL defines it, and POOL needs the node type first. */
struct edge { uint32_t slot, gen; };
struct gnode_data { int label; int visited; int nedges; struct edge edge[MAX_EDGES]; };
POOL(gnode, struct gnode_data);

static bool add_edge(gnode_pool *g, gnode_id from, gnode_id to) {
  struct gnode_data *_Nullable n = gnode_get(g, from);
  if (!n || n->nedges == MAX_EDGES)
    return false;
  n->edge[n->nedges].slot = to.slot;
  n->edge[n->nedges].gen = to.gen;
  n->nedges++;
  return true;
}

/* Sums the labels reachable from 'at'; an edge to a removed node is skipped. */
static int dfs(gnode_pool *g, gnode_id at) {
  struct gnode_data *_Nullable n = gnode_get(g, at);
  if (!n || n->visited)
    return 0;
  n->visited = 1;
  int sum = n->label;
  int nedges = n->nedges;
  for (int i = 0; i < nedges; i++) {
    struct gnode_data *_Nullable again = gnode_get(g, at);
    if (!again)
      break;
    gnode_id next = {again->edge[i].slot, again->edge[i].gen};
    sum += dfs(g, next);
  }
  return sum;
}

int main(void) {
  gnode_pool g = {0};
  gnode_id id[6];
  for (int i = 0; i < 6; i++) {
    if (!gnode_add(&g, &id[i])) {
      gnode_free(&g);
      return 1;
    }
    struct gnode_data *_Nullable n = gnode_get(&g, id[i]);
    if (n)
      n->label = 1 << i;
  }
  /* 0 -> 1 -> 2 -> 0 (a cycle), 1 -> 3, 3 -> 4, 5 alone */
  bool ok = add_edge(&g, id[0], id[1]) && add_edge(&g, id[1], id[2]) && add_edge(&g, id[2], id[0]) &&
            add_edge(&g, id[1], id[3]) && add_edge(&g, id[3], id[4]);
  int all = dfs(&g, id[0]);
  printf("reachable=%d\n", all);
  ok = ok && all == 1 + 2 + 4 + 8 + 16;
  /* remove 3: its handle goes stale, and the edge 1 -> 3 leads nowhere */
  ok = ok && gnode_remove(&g, id[3]) && !gnode_get(&g, id[3]);
  for (int i = 0; i < 6; i++) {
    struct gnode_data *_Nullable n = gnode_get(&g, id[i]);
    if (n)
      n->visited = 0;
  }
  int after = dfs(&g, id[0]);
  printf("after remove=%d\n", after);
  ok = ok && after == 1 + 2 + 4;
  gnode_free(&g);
  return ok ? 0 : 1;
}
