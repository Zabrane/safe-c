// A macro in an API notes type string expands in place, even one that expands
// to a [[]] attribute (it used to be lexed after the rest of the type).
// RUN: rm -rf %t && split-file %s %t
// RUN: %clang_cc1 -fapinotes -fsyntax-only -I %t/inc -ast-dump -ast-dump-filter take %t/a.c 2>&1 | FileCheck %s
// CHECK-NOT: error
// CHECK: FunctionDecl {{.*}} take 'struct pkt *(const struct pkt * _Nullable) {{\[\[}}clang::annotate_type(...)]]'

//--- inc/lib/APINotes.apinotes
Name: lib
Functions:
- Name: take
  ResultType: 'struct pkt *OWNED'
  Parameters:
  - Position: 0
    Type: 'const struct pkt *NULLABLE'
//--- inc/lib/lib.h
struct pkt;
struct pkt *take(const struct pkt *p);
//--- a.c
#define OWNED [[clang::annotate_type("owned")]]
#define NULLABLE _Nullable
#include <lib/lib.h>
