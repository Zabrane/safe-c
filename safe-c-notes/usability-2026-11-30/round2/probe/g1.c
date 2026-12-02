/* A global constant pointer to a string literal. Compile with -DA, -DB or -DC:
   each is rejected where it is used. Only the array form (no -D) is accepted. */
#include <stdio.h>
#if defined(A)
static const char *text = "one";              /* "put 'const' after the '*'" */
#elif defined(B)
static const char *const text = "one";        /* as told: "a constant pointer has no ownership rule" */
#elif defined(C)
static const char *_Static const text = "one"; /* the same */
#else
static const char text[] = "one";
#endif
int main(void) {
  puts(text);
  return 0;
}
