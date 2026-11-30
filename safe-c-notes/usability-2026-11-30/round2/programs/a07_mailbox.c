/* A bounded mailbox: a ring of owned messages. Sending moves a message in, receiving moves it out. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct message { int from; size_t len; char *_Owned _Nullable __counted_by(len) body; };

#define SLOTS 4
struct mailbox {
  struct message *_Owned _Nullable slot[SLOTS];
  unsigned head, count;
};

static void message_free(struct message *_Owned _Nullable m) {
  if (!m)
    return;
  free(_Take(m->body));
  free(m);
}

static struct message *_Owned _Nullable message_new(int from, const char *text) {
  struct message *_Owned _Nullable m = calloc(1, sizeof *m);
  if (!m)
    return NULL;
  size_t n = strlen(text);
  char *_Owned _Nullable body = malloc(n + 1);
  if (!body) {
    free(m);
    return NULL;
  }
  memcpy(body, __null_terminated_to_indexable(text), n); /* the bounds leave the terminator out */
  body[n] = '\0';
  m->from = from;
  m->body = body;
  m->len = n + 1;
  return m;
}

/* Takes m; if the box is full it is handed back. */
static struct message *_Owned _Nullable mailbox_send(struct mailbox *b, struct message *_Owned m) {
  if (b->count == SLOTS)
    return m;
  unsigned at = (b->head + b->count) % SLOTS;
  b->slot[at] = m;
  b->count++;
  return NULL;
}

static struct message *_Owned _Nullable mailbox_receive(struct mailbox *b) {
  if (b->count == 0)
    return NULL;
  struct message *_Owned _Nullable m = _Take(b->slot[b->head]);
  b->head = (b->head + 1) % SLOTS;
  b->count--;
  return m;
}

static void mailbox_clear(struct mailbox *b) {
  for (unsigned i = 0; i < SLOTS; i++)
    message_free(_Take(b->slot[i]));
  b->head = b->count = 0;
}

int main(void) {
  static const char *const texts[] = {"hello", "how are you", "fine", "bye", "one too many"};
  struct mailbox box = {0};
  int refused = 0;
  for (int i = 0; i < 5; i++) {
    struct message *_Owned _Nullable m = message_new(i, texts[i]);
    if (!m) {
      mailbox_clear(&box);
      return 1;
    }
    struct message *_Owned _Nullable back = mailbox_send(&box, m);
    if (back) {
      refused++;
      message_free(back);
    }
  }
  size_t total = 0;
  for (int i = 0; i < 2; i++) {
    struct message *_Owned _Nullable m = mailbox_receive(&box);
    if (m && m->body) {
      printf("%d: ", m->from);
      fwrite(m->body, 1, m->len - 1, stdout);
      putchar('\n');
      total += m->len;
    }
    message_free(m);
  }
  int ok = refused == 1 && total == 6 + 12 && box.count == 2;
  mailbox_clear(&box);
  return ok ? 0 : 1;
}
