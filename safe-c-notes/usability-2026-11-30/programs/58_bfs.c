/* Breadth-first search over a small graph in adjacency lists made of indexes. */
#include <stdio.h>
#include <stdlib.h>

struct graph {
  int n;
  int m; /* edges stored */
  int *_Owned _Nullable __counted_by(n) first; /* first edge of each vertex, or -1 */
  int cap;
  int *_Owned _Nullable __counted_by(cap) to;
  int *_Owned _Nullable __counted_by(cap) next;
};

static void graph_free(struct graph *_Empties g) {
  free(_Take(g->first));
  free(_Take(g->to));
  free(_Take(g->next));
  g->m = 0;
}

static int graph_init(struct graph *g, int n, int max_edges) {
  int *_Owned _Nullable first = calloc((size_t)n, sizeof(int));
  int *_Owned _Nullable to = calloc((size_t)max_edges, sizeof(int));
  int *_Owned _Nullable next = calloc((size_t)max_edges, sizeof(int));
  if (!first || !to || !next) {
    free(first);
    free(to);
    free(next);
    return 0;
  }
  for (int i = 0; i < n; i++)
    first[i] = -1;
  graph_free(g);
  _Set(g->first, g->n, first, n);
  g->to = to;
  g->next = next;
  g->cap = max_edges;
  return 1;
}

static int add_edge(struct graph *g, int a, int b) {
  if (!g->first || !g->to || !g->next || g->m + 2 > g->cap)
    return 0;
  g->to[g->m] = b;
  g->next[g->m] = g->first[a];
  g->first[a] = g->m++;
  g->to[g->m] = a;
  g->next[g->m] = g->first[b];
  g->first[b] = g->m++;
  return 1;
}

/* Distance from 'from' to 'to' in edges, or -1. */
static int bfs(const struct graph *g, int from, int to) {
  int dist[32], queue[32];
  if (g->n > 32 || !g->first || !g->to || !g->next)
    return -1;
  for (int i = 0; i < g->n; i++)
    dist[i] = -1;
  int head = 0, tail = 0;
  dist[from] = 0;
  queue[tail++] = from;
  while (head < tail) {
    int v = queue[head++];
    if (v == to)
      return dist[v];
    for (int e = g->first[v]; e != -1; e = g->next[e]) {
      int w = g->to[e];
      if (dist[w] == -1) {
        dist[w] = dist[v] + 1;
        queue[tail++] = w;
      }
    }
  }
  return -1;
}

int main(void) {
  struct graph g = {0};
  if (!graph_init(&g, 8, 32)) {
    graph_free(&g);
    return 1;
  }
  int ok = add_edge(&g, 0, 1) && add_edge(&g, 1, 2) && add_edge(&g, 2, 3) && add_edge(&g, 0, 4) &&
           add_edge(&g, 4, 3) && add_edge(&g, 5, 6);
  int a = bfs(&g, 0, 3), b = bfs(&g, 0, 6), c = bfs(&g, 2, 4);
  graph_free(&g);
  printf("%d %d %d\n", a, b, c);
  return ok && a == 2 && b == -1 && c == 2 ? 0 : 1;
}
