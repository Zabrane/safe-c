// Build from the repo root: build.noindex/bin/clang -fsafe-c -isysroot $(xcrun --show-sdk-path) safe-c-std/tests/net.c -o /tmp/net
/* A connection to ourselves: what one side sends, the other receives. */
#include "../net.h"
#include <stdio.h>
#define CHECK(x) do { if (!(x)) { printf("line %d: %s\n", __LINE__, #x); exit(1); } } while (0)

int main(void) {
  int s = net_listen(0);
  CHECK(s >= 0);
  int port = net_port(s);
  CHECK(port > 0);
  int c = net_connect(port);
  CHECK(c >= 0);
  int a = net_accept(s);
  CHECK(a >= 0);
  CHECK(net_send(c, STR("ping")) == 0);
  char buf[16];
  long n = net_recv(a, buf, sizeof buf);
  CHECK(n == 4);
  CHECK(str_eq((struct str){buf, (size_t)n}, STR("ping")));
  net_close(c);
  CHECK(net_recv(a, buf, sizeof buf) == 0);
  CHECK(net_systemd() == -1);
  net_close(a);
  net_close(s);
  return 0;
}
