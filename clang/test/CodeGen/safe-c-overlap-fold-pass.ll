; SafeCOverlapFoldPass on hand-written checks of the shape clang emits for a
; Safe C copy: 'D + N <= S || S + N <= D', tagged !safec.overlap. A check is
; replaced by 'true' only when one side is a local whose provenance never
; escapes and the other side is not computed from it. Every case where that
; cannot be shown must keep its check.
; RUN: opt -passes=safec-overlap-fold -S %s | FileCheck %s

target datalayout = "e-m:o-p:64:64-i64:64-i128:128-n32:64-S128"

@g = global ptr null
@gi = global i64 0
declare void @keep(ptr)
declare void @look(ptr captures(none))
declare void @llvm.memcpy.p0.p0.i64(ptr, ptr, i64, i1)

; A local filled from a parameter: folded, and the ptrtoints go with it.
; CHECK-LABEL: define i64 @fold_param(
; CHECK-NOT: ptrtoint
; CHECK: br i1 true
define i64 @fold_param(ptr %s) {
  %l = alloca i64
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c2, %c1, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  call void @llvm.memcpy.p0.p0.i64(ptr %l, ptr %s, i64 8, i1 false)
  %v = load i64, ptr %l
  ret i64 %v
}

; The local on the source side, a variable size, the compares written the
; other way round, and a logical 'or' with an 'N == 0' term: folded.
; CHECK-LABEL: define void @fold_src_side(
; CHECK: %ok = or i1 true
define void @fold_src_side(ptr %d, i64 %n) {
  %l = alloca [64 x i8]
  %di = ptrtoint ptr %d to i64
  %si = ptrtoint ptr %l to i64
  %e1 = add i64 %n, %di
  %c1 = icmp uge i64 %si, %e1
  %e2 = add i64 %si, %n
  %c2 = icmp ule i64 %e2, %di
  %apart = select i1 %c1, i1 true, i1 %c2, !safec.overlap !0
  %z = icmp eq i64 %n, 0
  %ok = or i1 %apart, %z
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  call void @llvm.memcpy.p0.p0.i64(ptr %d, ptr %l, i64 %n, i1 false)
  ret void
}

; Comparing the local's address with another pointer, and passing it to a
; call that does not keep it, do not let anything else reach it: folded.
; CHECK-LABEL: define i1 @fold_address_compared(
; CHECK: br i1 true
define i1 @fold_address_compared(ptr %s) {
  %l = alloca i64
  %same = icmp eq ptr %l, %s
  call void @look(ptr %l)
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret i1 %same
}

; Both sides inside one local ('u.a = u.b.a'): kept, this one overlaps.
; CHECK-LABEL: define void @keep_same_local(
; CHECK: br i1 %ok
define void @keep_same_local() {
  %u = alloca [260 x i8]
  %b = getelementptr i8, ptr %u, i64 4
  %d = ptrtoint ptr %u to i64
  %si = ptrtoint ptr %b to i64
  %e1 = add i64 %d, 256
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 256
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; Both sides a GEP into the same local: kept.
; CHECK-LABEL: define void @keep_gep_both(
; CHECK: br i1 %ok
define void @keep_gep_both(i64 %i, i64 %j) {
  %l = alloca [64 x i8]
  %p = getelementptr i8, ptr %l, i64 %i
  %q = getelementptr i8, ptr %l, i64 %j
  %d = ptrtoint ptr %p to i64
  %si = ptrtoint ptr %q to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The local's address is stored, so the parameter may point into it: kept.
; CHECK-LABEL: define void @keep_stored(
; CHECK: br i1 %ok
define void @keep_stored(ptr %s) {
  %l = alloca i64
  store ptr %l, ptr @g
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The local is passed to a call that may keep it: kept.
; CHECK-LABEL: define void @keep_passed(
; CHECK: br i1 %ok
define void @keep_passed(ptr %s) {
  %l = alloca i64
  call void @keep(ptr %l)
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The local turned into an integer outside the check: kept.
; CHECK-LABEL: define void @keep_ptrtoint_elsewhere(
; CHECK: br i1 %ok
define void @keep_ptrtoint_elsewhere(ptr %s) {
  %l = alloca i64
  %x = ptrtoint ptr %l to i64
  store i64 %x, ptr @gi
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The check's own integer address also leaks out (shared by CSE): kept.
; CHECK-LABEL: define void @keep_check_int_leaks(
; CHECK: br i1 %ok
define void @keep_check_int_leaks(ptr %s) {
  %l = alloca i64
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  store i64 %e1, ptr @gi
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The other side may be the local, through a select: kept.
; CHECK-LABEL: define void @keep_select(
; CHECK: br i1 %ok
define void @keep_select(ptr %s, i1 %c) {
  %l = alloca [16 x i8]
  %q0 = getelementptr i8, ptr %l, i64 4
  %q = select i1 %c, ptr %q0, ptr %s
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %q to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The other side may be the local, through a phi: kept.
; CHECK-LABEL: define void @keep_phi(
; CHECK: br i1 %ok
define void @keep_phi(ptr %s, i1 %c) {
entry:
  %l = alloca [16 x i8]
  br i1 %c, label %a, label %b
a:
  %q0 = getelementptr i8, ptr %l, i64 4
  br label %b
b:
  %q = phi ptr [ %q0, %a ], [ %s, %entry ]
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %q to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; The local's side is itself a select between two locals: no single object,
; and the other side a parameter: kept.
; CHECK-LABEL: define void @keep_select_on_local_side(
; CHECK: br i1 %ok
define void @keep_select_on_local_side(ptr %s, i1 %c) {
  %l1 = alloca i64
  %l2 = alloca i64
  %p = select i1 %c, ptr %l1, ptr %l2
  %d = ptrtoint ptr %p to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; Not tagged: kept, whatever its shape.
; CHECK-LABEL: define void @keep_untagged(
; CHECK: br i1 %ok
define void @keep_untagged(ptr %s) {
  %l = alloca i64
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; Tagged, but the two compares use different sizes: not the shape, kept.
; CHECK-LABEL: define void @keep_wrong_shape(
; CHECK: br i1 %ok
define void @keep_wrong_shape(ptr %s) {
  %l = alloca i64
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 4
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; Tagged, but an 'and' rather than an 'or': kept.
; CHECK-LABEL: define void @keep_and(
; CHECK: br i1 %ok
define void @keep_and(ptr %s) {
  %l = alloca i64
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %s to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = and i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %cont, label %trap
trap:
  call void @llvm.trap()
  unreachable
cont:
  ret void
}

; Unreachable code where two GEPs use each other: the lookup stops at the
; limit on a pointer it could still strip, so the check is kept.
; CHECK-LABEL: define void @keep_self_gep(
; CHECK: br i1 %ok
define void @keep_self_gep() {
entry:
  %l = alloca i64
  ret void
dead:
  %g = getelementptr i8, ptr %h, i64 1
  %h = getelementptr i8, ptr %g, i64 1
  %d = ptrtoint ptr %l to i64
  %si = ptrtoint ptr %g to i64
  %e1 = add i64 %d, 8
  %c1 = icmp ule i64 %e1, %si
  %e2 = add i64 %si, 8
  %c2 = icmp ule i64 %e2, %d
  %ok = or i1 %c1, %c2, !safec.overlap !0
  br i1 %ok, label %dead, label %trap
trap:
  call void @llvm.trap()
  unreachable
}

!0 = !{}
