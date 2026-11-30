/* A fixed-block allocator with no malloc: blocks in a static array, a free list
   of block numbers. A block is named by its number, not by a pointer. */
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#define NBLOCKS 6
#define NONE (-1)

struct msg { uint16_t id; uint8_t data[14]; };

struct block {
  int next_free; /* while the block is free */
  struct msg msg;
};

/* One thread: set up before anything else runs. */
__unsafe static struct block blocks[NBLOCKS];
__unsafe static int free_list = NONE;

static void pool_init(void) {
  for (int i = 0; i < NBLOCKS - 1; i++)
    blocks[i].next_free = i + 1;
  blocks[NBLOCKS - 1].next_free = NONE;
  free_list = 0;
}

static int msg_alloc(void) {
  int b = free_list;
  if (b < 0 || b >= NBLOCKS)
    return NONE;
  free_list = blocks[b].next_free;
  blocks[b].msg.id = 0;
  return b;
}

static void msg_free(int b) {
  if (b < 0 || b >= NBLOCKS)
    return;
  blocks[b].next_free = free_list;
  free_list = b;
}

int main(void) {
  int held[NBLOCKS + 1];
  pool_init();
  int got = 0;
  for (int i = 0; i < NBLOCKS + 1; i++) {
    held[i] = msg_alloc();
    if (held[i] != NONE) {
      blocks[held[i]].msg.id = (uint16_t)(i + 1);
      got++;
    }
  }
  if (got != NBLOCKS || held[NBLOCKS] != NONE)
    return 1;
  msg_free(held[2]);
  msg_free(held[4]);
  int a = msg_alloc();
  int b = msg_alloc();
  int c = msg_alloc();
  printf("%d %d %d\n", a == held[4], b == held[2], c == NONE);
  return a == held[4] && b == held[2] && c == NONE ? 0 : 1;
}
