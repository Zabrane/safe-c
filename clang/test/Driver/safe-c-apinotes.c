// -fsafe-c reads API notes, so a library's contracts can sit beside its headers.
// RUN: %clang -### -fsafe-c -fsyntax-only %s 2>&1 | FileCheck %s
// RUN: %clang -### -fsafe-c -fno-apinotes -fsyntax-only %s 2>&1 | FileCheck --check-prefix=OFF %s
// CHECK: "-fapinotes"
// OFF-NOT: "-fapinotes"
