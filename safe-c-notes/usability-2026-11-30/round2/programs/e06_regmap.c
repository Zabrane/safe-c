/* A UART register map: mask and shift macros over raw 32-bit words. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

/* ctrl: enable[0] parity[2:1] stop_bits[3] word_len[7:4] baud_div[23:8] */
#define CTRL_ENABLE (1u << 0)
#define CTRL_PARITY_SHIFT 1
#define CTRL_WORD_LEN_SHIFT 4
#define CTRL_BAUD_DIV_SHIFT 8
#define CTRL_BAUD_DIV_MASK (0xFFFFu << CTRL_BAUD_DIV_SHIFT)

struct uart_regs {
  uint32_t ctrl;
  uint32_t status;
  uint32_t data;
};

#define STATUS_TX_READY (1u << 0)
#define STATUS_RX_AVAIL (1u << 1)
#define STATUS_ERR_SHIFT 4
#define STATUS_ERR_MASK (0xFu << STATUS_ERR_SHIFT)

/* The "device": in real firmware this would be a fixed address. */

static void uart_init(struct uart_regs *u, unsigned baud_div) {
  u->ctrl = (8u << CTRL_WORD_LEN_SHIFT) | (2u << CTRL_PARITY_SHIFT) |
            ((baud_div << CTRL_BAUD_DIV_SHIFT) & CTRL_BAUD_DIV_MASK) | CTRL_ENABLE;
  u->status = STATUS_TX_READY;
}

static int uart_error(const struct uart_regs *u) {
  return (int)((u->status & STATUS_ERR_MASK) >> STATUS_ERR_SHIFT);
}

static int uart_putc(struct uart_regs *u, char c) {
  if (!(u->status & STATUS_TX_READY))
    return -1;
  u->data = (uint8_t)c;
  return 0;
}

int main(void) {
  struct uart_regs fake_device = {0, 0, 0};
  struct uart_regs *u = &fake_device;
  uart_init(u, 0x1A0);
  printf("ctrl=%08X\n", u->ctrl);
  if (u->ctrl != ((1u) | (2u << 1) | (8u << 4) | (0x1A0u << 8)))
    return 1;
  if (uart_putc(u, 'A') != 0 || u->data != 'A')
    return 1;
  u->status = (u->status & ~STATUS_ERR_MASK) | (5u << STATUS_ERR_SHIFT);
  u->status &= ~STATUS_TX_READY;
  if (uart_putc(u, 'B') != -1)
    return 1;
  return uart_error(u) == 5 ? 0 : 1;
}
