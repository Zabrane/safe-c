#include <stdio.h>
#include <string.h>
size_t count(const char *s, char c) {
  size_t n = 0;
  for (size_t i = 0; s[i]; i++)
    if (s[i] == c) n++;
  return n;
}
size_t count2(const char *s, char c) {
  size_t n = 0;
  for (; *s; s++)
    if (*s == c) n++;
  return n;
}
int main(void) {
  const char *msg = "hello";
  char buf[16] = "hello";
  return (int)(count2(msg, 'l') + count2(buf, 'l') + count2("lit", 'l'));
}
