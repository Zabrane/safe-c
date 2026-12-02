/* Binary search tree with owned children: insert, in-order walk, free. */
#include <stdio.h>
#include <stdlib.h>

struct tree {
  int key;
  struct tree *_Owned _Nullable left;
  struct tree *_Owned _Nullable right;
};

static struct tree *_Owned _Nullable insert(struct tree *_Owned _Nullable t, int key) {
  if (!t) {
    t = calloc(1, sizeof *t);
    if (t)
      t->key = key;
    return t;
  }
  if (key < t->key)
    t->left = insert(_Take(t->left), key);
  else if (key > t->key)
    t->right = insert(_Take(t->right), key);
  return t;
}

static size_t walk(const struct tree *_Nullable t, int *__counted_by(n) out, size_t n, size_t at) {
  if (!t)
    return at;
  at = walk(t->left, out, n, at);
  if (at < n)
    out[at++] = t->key;
  return walk(t->right, out, n, at);
}

static void tree_free(struct tree *_Owned _Nullable t) {
  if (!t)
    return;
  tree_free(_Take(t->left));
  tree_free(_Take(t->right));
  free(t);
}

int main(void) {
  int keys[] = {50, 30, 70, 20, 40, 60, 80, 30};
  struct tree *_Owned _Nullable root = NULL;
  for (size_t i = 0; i < sizeof keys / sizeof keys[0]; i++)
    root = insert(root, keys[i]);
  int sorted[16];
  size_t n = walk(root, sorted, 16, 0);
  int ok = n == 7;
  for (size_t i = 1; i < n; i++)
    if (sorted[i - 1] >= sorted[i])
      ok = 0;
  tree_free(root);
  printf("%zu\n", n);
  return ok ? 0 : 1;
}
