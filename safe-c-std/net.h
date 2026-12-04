/* TCP sockets on the local machine, for a service behind a proxy (nginx).
   The socket API's address structs are cast to 'struct sockaddr *', which
   Safe C refuses, so those three calls are in small '__unsafe' functions
   here, once; recv and send are checked against their sizes like any libc
   call.

     int s = net_listen(8080);           127.0.0.1:8080, or -1
     int c = net_accept(s);              the next connection, or -1
     long n = net_recv(c, buf, sizeof buf);
     net_send(c, "hello", 5);            all of it, or -1
     net_close(c);

   Under systemd socket activation, net_systemd() is the socket it passed. */
#ifndef SAFEC_NET_H
#define SAFEC_NET_H
#include "safec.h"
#include <arpa/inet.h>
#include <netinet/in.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
#if defined(__clang__)
#pragma clang assume_nonnull begin
#endif

/* The socket API takes each address as a 'struct sockaddr *': these casts
   are the only unchecked code here. */
__unsafe static inline int net_bind_(int s, const struct sockaddr_in *a) {
  int one = 1;
  return setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one) == 0 &&
                 bind(s, (const struct sockaddr *)a, sizeof *a) == 0
             ? 0
             : -1;
}
__unsafe static inline int net_connect_(int s, const struct sockaddr_in *a) {
  return connect(s, (const struct sockaddr *)a, sizeof *a);
}
__unsafe static inline int net_name_(int s, struct sockaddr_in *a) {
  socklen_t n = sizeof *a;
  return getsockname(s, (struct sockaddr *)a, &n);
}

static inline struct sockaddr_in net_loopback_(int port) {
  struct sockaddr_in a = {0};
  a.sin_family = AF_INET;
  a.sin_port = htons((unsigned short)port);
  a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  return a;
}

/* A socket listening on 127.0.0.1:port (0: any free port), or -1. */
static inline int net_listen(int port) {
  int s = socket(AF_INET, SOCK_STREAM, 0);
  if (s < 0)
    return -1;
  struct sockaddr_in a = net_loopback_(port);
  if (net_bind_(s, &a) != 0 || listen(s, 128) != 0) {
    close(s);
    return -1;
  }
  return s;
}

/* The port a socket is bound to, or -1. */
static inline int net_port(int s) {
  struct sockaddr_in a = {0};
  return net_name_(s, &a) == 0 ? ntohs(a.sin_port) : -1;
}

/* A connection to 127.0.0.1:port, or -1. */
static inline int net_connect(int port) {
  int s = socket(AF_INET, SOCK_STREAM, 0);
  if (s < 0)
    return -1;
  struct sockaddr_in a = net_loopback_(port);
  if (net_connect_(s, &a) != 0) {
    close(s);
    return -1;
  }
  return s;
}

/* The socket systemd passed (LISTEN_FDS, for this process), or -1. */
static inline int net_systemd(void) {
  const char *_Nullable pid = getenv("LISTEN_PID");
  if (!pid || strtol(pid, NULL, 10) != (long)getpid())
    return -1;
  const char *_Nullable fds = getenv("LISTEN_FDS");
  return fds && strtol(fds, NULL, 10) >= 1 ? 3 : -1;
}

/* The next connection on s, or -1 (errno says why). */
static inline int net_accept(int s) { return accept(s, NULL, NULL); }

/* Up to n bytes into buf: how many, 0 at the end of the stream, or -1. */
static inline long net_recv(int fd, char *__counted_by(n) buf, size_t n) {
  return (long)recv(fd, buf, n, 0);
}

/* All n bytes of buf: 0, or -1. */
static inline int net_send(int fd, const char *__counted_by(n) buf, size_t n) {
  size_t done = 0;
  while (done < n) {
    long k = (long)send(fd, buf + done, n - done, 0);
    if (k <= 0)
      return -1;
    done += (size_t)k;
  }
  return 0;
}

static inline void net_close(int fd) { close(fd); }

#if defined(__clang__)
#pragma clang assume_nonnull end
#endif
#endif
