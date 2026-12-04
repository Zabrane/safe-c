// The facts safec-migrate reads (SafeCInferBounds.cpp), from plain C.
// RUN: %clang_cc1 -triple arm64-apple-macosx13 -fsyntax-only -mllvm -safe-c-infer-bounds %s | FileCheck %s
// Anywhere in the output, not only after the last match:
// RUN: %clang_cc1 -triple arm64-apple-macosx13 -fsyntax-only -mllvm -safe-c-infer-bounds %s \
// RUN:   | FileCheck %s --check-prefix=NONE --implicit-check-not="safec-param: cp 1" --implicit-check-not="safec-param: arr 0"
// NONE: safec-

typedef unsigned char u8;
typedef unsigned int u32;
void *memcpy(void *, const void *, unsigned long);

// Indexed by constants 0..3: needs 4.
// CHECK-DAG: safec-param: {{.*}}safe-c-infer-bounds.c#rd4 0 {{.*}}safe-c-infer-bounds.c:[[@LINE+2]]:{{[0-9]+}} p
// CHECK-DAG: safec-need: {{.*}}safe-c-infer-bounds.c#rd4 0 4
static u32 rd4(const u8 *p) { return p[0] | p[3]; }

// Passed on unchanged: needs what rd4 needs (migrate.ts solves it).
// CHECK-DAG: safec-pass: hdr 0 {{.*}}#rd4 0
u32 hdr(const u8 *h) { return rd4(h); }

// Calls into rd4: a caller's parameter, a 2-element array, a local array.
// CHECK-DAG: safec-arg: {{.*}}#rd4 0 param hdr 0
// CHECK-DAG: safec-arg: {{.*}}#rd4 0 array 2
u32 small(void) { u8 b[2] = {0}; return rd4(b); }
// CHECK-DAG: safec-arg: {{.*}}#rd4 0 local
u32 offset(void) { u8 b[8] = {0}; return rd4(b + 2); }
// A local copied from a parameter has one element's bounds: other.
// CHECK-DAG: safec-arg: {{.*}}#rd4 0 other
u32 copied(const u8 *q) { const u8 *c = q; c = q; return rd4(c) + q[0]; }

// Used as a pointer: its type must not change.
// CHECK-DAG: safec-address-taken: cb
void cb(u8 *o) { o[0] = 1; o[3] = 2; }
void (*table[])(u8 *) = {cb};

// 'y + 1' handed to memcpy may be read past index 1: no facts for y.
void cp(u32 *a, const u32 *y, int len) { memcpy(a, y + 1, len * 4); }

// Written as an array: it has a size already.
u32 arr(const u32 x[16]) { return x[0] + x[1]; }
