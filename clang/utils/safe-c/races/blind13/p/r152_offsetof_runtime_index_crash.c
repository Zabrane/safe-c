// offsetof with an index known only at run time.
#include <stddef.h>
struct S { int a[4]; };
int main(void) { int k = 1; size_t o = offsetof(struct S, a[k]); return (int)o - 4; }
