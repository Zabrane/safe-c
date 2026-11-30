/* A tree kept in one array with parent indexes: depth and path to the root. */
#include <stdio.h>
#include <string.h>

#define MAX_NODES 16
#define NO_PARENT (-1)

struct node {
  char name[12];
  int parent;
};

struct tree {
  struct node nodes[MAX_NODES];
  int n;
};

static int tree_add(struct tree *t, const char *name, int parent) {
  if (t->n == MAX_NODES || parent >= t->n)
    return -1;
  struct node *nd = &t->nodes[t->n];
  strlcpy(nd->name, name, sizeof nd->name);
  nd->parent = parent;
  return t->n++;
}

static int depth(const struct tree *t, int i) {
  int d = 0;
  while (i >= 0 && i < t->n && t->nodes[i].parent != NO_PARENT) {
    i = t->nodes[i].parent;
    d++;
  }
  return d;
}

static void path(const struct tree *t, int i, char *__counted_by(cap) out, size_t cap) {
  if (i < 0 || i >= t->n)
    return;
  if (t->nodes[i].parent != NO_PARENT)
    path(t, t->nodes[i].parent, out, cap);
  strlcat(out, "/", cap);
  char name[12];
  memcpy(name, t->nodes[i].name, sizeof name);
  strlcat(out, name, cap);
}

int main(void) {
  struct tree t = {0};
  int root = tree_add(&t, "usr", NO_PARENT);
  int local = tree_add(&t, "local", root);
  int bin = tree_add(&t, "bin", local);
  int share = tree_add(&t, "share", root);
  char buf[64] = "";
  path(&t, bin, buf, sizeof buf);
  printf("%s %d %d\n", buf, depth(&t, bin), depth(&t, share));
  return strcmp(buf, "/usr/local/bin") == 0 && depth(&t, bin) == 2 && depth(&t, share) == 1 ? 0 : 1;
}
