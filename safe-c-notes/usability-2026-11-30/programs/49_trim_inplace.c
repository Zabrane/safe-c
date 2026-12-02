/* Trim a string in place: cut the tail, return a pointer past the leading blanks. */
#include <ctype.h>
#include <stdio.h>
#include <string.h>

static char *__null_terminated trim(char *__counted_by(n) s, size_t n) {
  size_t end = strnlen(s, n);
  while (end > 0 && isspace((unsigned char)s[end - 1]))
    end--;
  if (end < n)
    s[end] = '\0';
  size_t start = 0;
  while (start < end && isspace((unsigned char)s[start]))
    start++;
  char *__null_terminated r;
  __unsafe { r = __unsafe_null_terminated_from_indexable(s + start); }
  return r;
}

int main(void) {
  char a[] = "   hello world \t\n";
  char b[] = "nothing";
  char c[] = "    ";
  char *__null_terminated ta = trim(a, sizeof a);
  char *__null_terminated tb = trim(b, sizeof b);
  char *__null_terminated tc = trim(c, sizeof c);
  printf("[%s] [%s] [%s]\n", ta, tb, tc);
  return strcmp(ta, "hello world") == 0 && strcmp(tb, "nothing") == 0 && tc[0] == '\0' ? 0 : 1;
}
