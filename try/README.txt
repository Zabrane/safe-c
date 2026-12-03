Small programs with one bug each. With the compiler installed (README, Get started), run them
from this directory:

  safecc use_after_free.c
  safecc leak.c
  safecc double_free.c
  safecc overflow.c
  safecc -fsafe-c-bounds=runtime overflow.c -o /tmp/overflow && /tmp/overflow; echo "exit $?"
  safecc -fsyntax-only struct_leaks.c

With a compiler you built, from the top of the repository:

  SDKROOT=$(xcrun --show-sdk-path) build.noindex/bin/clang -fsafe-c try/use_after_free.c
  SDKROOT=$(xcrun --show-sdk-path) build.noindex/bin/clang -fsafe-c try/leak.c
  SDKROOT=$(xcrun --show-sdk-path) build.noindex/bin/clang -fsafe-c try/double_free.c
  SDKROOT=$(xcrun --show-sdk-path) build.noindex/bin/clang -fsafe-c try/overflow.c
  SDKROOT=$(xcrun --show-sdk-path) build.noindex/bin/clang -fsafe-c -fsafe-c-bounds=runtime try/overflow.c -o /tmp/overflow && /tmp/overflow; echo "exit $?"

  SDKROOT=$(xcrun --show-sdk-path) build.noindex/bin/clang -fsafe-c -fsyntax-only try/struct_leaks.c

The first four are compile errors; each file shows its error, copied from the compiler, under the line it points at. struct_leaks.c has four leaks inside structs, each next to the correct version. overflow.c reads one past the end: the compiler cannot prove i < n, so it is an error until a check makes it provable. With -fsafe-c-bounds=runtime it compiles instead, and stops at the bad read (exit 133) rather than reading past the array.
Edit them and rerun: fix the bug and the error goes away.
