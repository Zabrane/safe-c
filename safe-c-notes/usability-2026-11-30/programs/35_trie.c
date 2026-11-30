/* A trie of lowercase words with owned children. */
#include <stdio.h>
#include <stdlib.h>

struct trie {
  struct trie *_Owned _Nullable kids[26];
  int end;
};

static int trie_insert(struct trie *root, const char *word) {
  struct trie *_Nullable t = root;
  for (; *word; word++) {
    if (!t)
      return 0;
    int c = *word - 'a';
    if (c < 0 || c >= 26)
      return 0;
    if (!t->kids[c]) {
      t->kids[c] = calloc(1, sizeof(struct trie));
      if (!t->kids[c])
        return 0;
    }
    t = t->kids[c];
  }
  if (!t)
    return 0;
  t->end = 1;
  return 1;
}

static int trie_has(const struct trie *root, const char *word) {
  const struct trie *_Nullable t = root;
  for (; *word; word++) {
    int c = *word - 'a';
    if (c < 0 || c >= 26 || !t || !t->kids[c])
      return 0;
    t = t->kids[c];
  }
  return t && t->end;
}

static void trie_free(struct trie *_Owned _Nullable t) {
  if (!t)
    return;
  for (int i = 0; i < 26; i++)
    trie_free(_Take(t->kids[i]));
  free(t);
}

int main(void) {
  struct trie *_Owned _Nullable root = calloc(1, sizeof *root);
  if (!root)
    return 1;
  int ok = trie_insert(root, "car") && trie_insert(root, "cart") && trie_insert(root, "dog");
  int hits = trie_has(root, "car") + trie_has(root, "cart") + trie_has(root, "dog");
  int misses = trie_has(root, "ca") + trie_has(root, "cat") + trie_has(root, "dogs");
  trie_free(root);
  printf("%d %d\n", hits, misses);
  return ok && hits == 3 && misses == 0 ? 0 : 1;
}
