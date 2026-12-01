#define _LIBC_BOUNDS_H_
#define _LIBC_COUNT(x)
#define _LIBC_COUNT_OR_NULL(x)
#define _LIBC_SIZE(x)
#define _LIBC_SIZE_OR_NULL(x)
#define _LIBC_ENDED_BY(x)
#define _LIBC_SINGLE
#define _LIBC_UNSAFE_INDEXABLE
#define _LIBC_CSTR
#define _LIBC_NULL_TERMINATED
#define _LIBC_FLEX_COUNT(FIELD, INTCOUNT) (INTCOUNT)
#define _LIBC_SINGLE_BY_DEFAULT()
#define _LIBC_PTRCHECK_REPLACED(R)
#define _LIBC_FORGE_PTR(P, S) (P)
#include <time.h>
int main(void) {
  char d[4];
  struct tm t = {0};
  size_t n = strftime(d, 64, "%Y-%m-%d %H:%M:%S", &t);
  return (int)n + d[0];
}
