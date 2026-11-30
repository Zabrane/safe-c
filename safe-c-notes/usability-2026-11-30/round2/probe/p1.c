/* pool.h: a graph node that holds handles to other nodes of its own pool.
   node_id is defined by POOL, and POOL needs struct node complete first. */
#include "pool.h"
struct node {
  int label;
  node_id next;   /* error: unknown type name 'node_id' */
};
POOL(node, struct node);
int main(void) {
  node_pool p = {0};
  node_id a;
  int ok = node_add(&p, &a);
  node_free(&p);
  return ok ? 0 : 1;
}
