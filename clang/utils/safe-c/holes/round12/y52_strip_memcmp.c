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
#include <stdlib.h>
#include <string.h>
int main(void) { char *_Owned _Nullable a = calloc(16, 1), *_Owned _Nullable b = calloc(16, 1); int r = 0; if (a && b) r = memcmp(a, b, 4096); free(a); free(b); return r; }
