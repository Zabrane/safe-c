/* The create/destroy pattern: a heap object that owns a heap buffer. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct buffer {
  size_t cap;
  unsigned char *_Owned _Nullable __counted_by(cap) data;
  size_t len;
};

static struct buffer *_Owned _Nullable buffer_new(size_t cap) {
  struct buffer *_Owned _Nullable b = calloc(1, sizeof *b);
  if (!b)
    return NULL;
  unsigned char *_Owned _Nullable d = calloc(cap, 1);
  if (!d) {
    free(b);
    return NULL;
  }
  _Set(b->data, b->cap, d, cap);
  return b;
}

static void buffer_destroy(struct buffer *_Owned _Nullable b) {
  if (!b)
    return;
  free(_Take(b->data));
  free(b);
}

static size_t buffer_write(struct buffer *b, const void *__sized_by(n) src, size_t n) {
  if (!b->data)
    return 0;
  if (n > b->cap - b->len) {
    n = b->cap - b->len;
    src = src;
  }
  memcpy(b->data + b->len, src, n);
  b->len += n;
  return n;
}

int main(void) {
  struct buffer *_Owned _Nullable b = buffer_new(8);
  if (!b)
    return 1;
  size_t a = buffer_write(b, "hello", 5);
  size_t c = buffer_write(b, "world", 5);
  int ok = a == 5 && c == 3 && b->len == 8 && b->data && memcmp(b->data, "hellowor", 8) == 0;
  printf("%zu %zu %zu\n", a, c, b->len);
  buffer_destroy(b);
  return ok ? 0 : 1;
}
