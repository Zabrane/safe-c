/* A heap-allocated circular queue of message structs. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct message {
  int id;
  char text[24];
};

struct mq {
  size_t cap;
  struct message *_Owned _Nullable __counted_by(cap) buf;
  size_t head, count;
};

static int mq_init(struct mq *q, size_t cap) {
  struct message *_Owned _Nullable buf = calloc(cap, sizeof *buf);
  if (!buf)
    return 0;
  free(_Take(q->buf));
  _Set(q->buf, q->cap, buf, cap);
  q->head = q->count = 0;
  return 1;
}

static int mq_send(struct mq *q, int id, const char *text) {
  if (!q->buf || q->count == q->cap)
    return 0;
  struct message *m = &q->buf[(q->head + q->count) % q->cap];
  m->id = id;
  strlcpy(m->text, text, sizeof m->text);
  q->count++;
  return 1;
}

static int mq_receive(struct mq *q, struct message *out) {
  if (!q->buf || q->count == 0)
    return 0;
  *out = q->buf[q->head];
  q->head = (q->head + 1) % q->cap;
  q->count--;
  return 1;
}

static void mq_free(struct mq *_Empties q) {
  free(_Take(q->buf));
  q->head = q->count = 0;
}

int main(void) {
  struct mq q = {0};
  if (!mq_init(&q, 4)) {
    mq_free(&q);
    return 1;
  }
  int sent = 0, got = 0, ids = 0;
  struct message m;
  for (int round = 0; round < 3; round++) {
    sent += mq_send(&q, round * 10 + 1, "ping");
    sent += mq_send(&q, round * 10 + 2, "pong");
    sent += mq_send(&q, round * 10 + 3, "a message that is too long to fit");
    while (mq_receive(&q, &m)) {
      got++;
      ids += m.id;
      if (strlen(m.text) >= sizeof m.text)
        got = -100;
    }
  }
  mq_free(&q);
  printf("%d %d %d\n", sent, got, ids);
  return sent == 9 && got == 9 && ids == 108 ? 0 : 1;
}
