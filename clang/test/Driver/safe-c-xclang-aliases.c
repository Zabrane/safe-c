// Model audit 2026-11-30: aliases of the bounds-safety switches passed with
// -Xclang turned every bounds check off under -fsafe-c.
// RUN: not %clang -fsafe-c -Xclang -fno-bounds-attributes -fsyntax-only %s 2>&1 | FileCheck %s --check-prefix=A
// RUN: not %clang -fsafe-c -Xclang -fno-experimental-bounds-safety -fsyntax-only %s 2>&1 | FileCheck %s --check-prefix=B
// A: invalid argument '-Xclang -fno-bounds-attributes' not allowed with '-fsafe-c'
// B: invalid argument '-Xclang -fno-experimental-bounds-safety' not allowed with '-fsafe-c'
int main(void) { return 0; }
