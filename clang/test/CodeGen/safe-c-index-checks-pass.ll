; SafeCIndexChecksPass on bounds checks of the shape clang emits for a Safe C
; subscript or conversion. A run of checks (upper, overflow, lower) on an
; access 'base + i*s' whose bounds are the same object becomes 'i >= lo' and
; 'i <= hi' (signed), and the compares they imply become constants. Every
; check whose bounds are not provably that object, or whose run has anything
; in between that touches memory, must keep its pointer compares.
; RUN: opt -passes=safec-index-checks -S %s | FileCheck %s

target datalayout = "e-m:o-p:64:64-i64:64-i128:128-n32:64-S128"

declare void @panic(ptr) noreturn
declare void @use(ptr)

; A fixed array member 'cells[512]' of 8-byte elements at offset 8 of %t.
; The access is used only after its checks, with 'i >= 0': it is in bounds
; wherever it is used.
; CHECK-LABEL: define i32 @fixed_array(
; CHECK: %p = getelementptr inbounds nuw [8 x i8], ptr %cells, i64 %i
; CHECK: %[[UP:.*]] = icmp sgt i64 %i, 511
; CHECK: br i1 %[[UP]], label %panic, label %c1
; CHECK: br i1 false, label %panic, label %c2
; CHECK: %[[LO:.*]] = icmp slt i64 %i, 0
; CHECK: br i1 %[[LO]], label %panic, label %ok
; CHECK-NOT: icmp {{.*}} ptr
define i32 @fixed_array(ptr %t, i64 %i) {
  %cells = getelementptr inbounds nuw i8, ptr %t, i64 8
  %upper = getelementptr inbounds nuw i8, ptr %t, i64 4104
  %p = getelementptr [8 x i8], ptr %cells, i64 %i
  %end = getelementptr i8, ptr %p, i64 8, !annotation !0
  %u = icmp ugt ptr %end, %upper, !annotation !0
  br i1 %u, label %panic, label %c1
c1:
  %o = icmp ugt ptr %p, %end, !annotation !0
  br i1 %o, label %panic, label %c2
c2:
  %l = icmp ult ptr %p, %cells, !annotation !1
  br i1 %l, label %panic, label %ok
ok:
  %f = getelementptr inbounds nuw i8, ptr %p, i64 4
  %v = load i32, ptr %f
  ret i32 %v
panic:
  %w = phi ptr [ @g1, %0 ], [ @g2, %c1 ], [ @g3, %c2 ]
  call void @panic(ptr %w)
  unreachable
}

; A counted pointer: upper 'p + n' with a run-time count, in the 'and' form
; (branch to the trap on false).
; CHECK-LABEL: define i32 @counted(
; CHECK: %[[UP:.*]] = icmp slt i64 %i, %n
; CHECK: br i1 %[[UP]], label %c1, label %panic
; CHECK: br i1 true, label %c2, label %panic
; CHECK: %[[LO:.*]] = icmp sge i64 %i, 0
; CHECK: br i1 %[[LO]], label %ok, label %panic
define i32 @counted(ptr %t, i64 %n, i64 %i) {
  %upper = getelementptr inbounds [8 x i8], ptr %t, i64 %n
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  %end = getelementptr [8 x i8], ptr %p, i64 1, !annotation !0
  %u = icmp ule ptr %end, %upper, !annotation !0
  br i1 %u, label %c1, label %panic
c1:
  %o = icmp ule ptr %p, %end, !annotation !0
  br i1 %o, label %c2, label %panic
c2:
  %l = icmp uge ptr %p, %t, !annotation !1
  br i1 %l, label %ok, label %panic
ok:
  %v = load i32, ptr %p
  ret i32 %v
panic:
  %w = phi ptr [ @g1, %0 ], [ @g2, %c1 ], [ @g3, %c2 ]
  call void @panic(ptr %w)
  unreachable
}

; A conversion of '&w[pos]' to a counted pointer: 'w <= w + pos <= w + size',
; merged into one branch. The access may point one past the end.
; CHECK-LABEL: define void @convert(
; CHECK-DAG: %[[UP:.*]] = icmp sgt i64 %pos, %size
; CHECK-DAG: %[[LO:.*]] = icmp slt i64 %pos, 0
; CHECK: select i1 %[[UP]], i1 true, i1 %[[LO]]
define void @convert(ptr %w, i64 %size, i64 %pos) {
  %upper = getelementptr inbounds nuw i8, ptr %w, i64 %size
  %p = getelementptr i8, ptr %w, i64 %pos
  %a = icmp ugt ptr %p, %upper, !annotation !2
  %b = icmp ugt ptr %w, %p, !annotation !2
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Strict compares and a constant offset on the access side: 'p + 2 < upper'
; and 'lower < p' over 4-byte elements of 10 bytes: i*4 + 3 <= 10, so i <= 1;
; 1 <= i*4, so i >= 1.
; CHECK-LABEL: define void @strict(
; CHECK: icmp sgt i64 %i, 1
; CHECK: icmp slt i64 %i, 1
define void @strict(ptr %t, i64 %i) {
  %upper = getelementptr inbounds nuw i8, ptr %t, i64 10
  %p = getelementptr [4 x i8], ptr %t, i64 %i
  %e = getelementptr i8, ptr %p, i64 2
  %a = icmp uge ptr %e, %upper, !annotation !0
  %b = icmp uge ptr %t, %p, !annotation !1
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; The access is also used before its checks, so it gets no flags there.
; CHECK-LABEL: define void @no_flags_used_early(
; CHECK: %p = getelementptr [8 x i8], ptr %t, i64 %i
; CHECK: icmp sgt i64 %i, 7
define void @no_flags_used_early(ptr %t, i64 %i) {
  %upper = getelementptr inbounds nuw i8, ptr %t, i64 64
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  call void @use(ptr %p)
  %end = getelementptr i8, ptr %p, i64 8
  %a = icmp ugt ptr %end, %upper, !annotation !0
  %b = icmp ult ptr %p, %t, !annotation !1
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: the upper bound is not inbounds, so it may not be a real address.
; CHECK-LABEL: define void @keep_upper_not_inbounds(
; CHECK: icmp ugt ptr
; CHECK: icmp ugt ptr
; CHECK-NOT: safec.idx
define void @keep_upper_not_inbounds(ptr %w, i64 %size, i64 %pos) {
  %upper = getelementptr i8, ptr %w, i64 %size
  %p = getelementptr i8, ptr %w, i64 %pos
  %a = icmp ugt ptr %p, %upper, !annotation !2
  %b = icmp ugt ptr %w, %p, !annotation !2
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: the bounds belong to another object than the access's base.
; CHECK-LABEL: define void @keep_other_base(
; CHECK: icmp ugt ptr
; CHECK: icmp ugt ptr
; CHECK-NOT: safec.idx
define void @keep_other_base(ptr %w, ptr %q, i64 %size, i64 %pos) {
  %upper = getelementptr inbounds nuw i8, ptr %w, i64 %size
  %p = getelementptr i8, ptr %q, i64 %pos
  %a = icmp ugt ptr %p, %upper, !annotation !2
  %b = icmp ugt ptr %w, %p, !annotation !2
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: only the upper check, no lower one; 'i <= hi' alone would let a
; negative index through.
; CHECK-LABEL: define void @keep_upper_only(
; CHECK: icmp ugt ptr
; CHECK-NOT: safec.idx
define void @keep_upper_only(ptr %w, i64 %pos) {
  %upper = getelementptr inbounds nuw i8, ptr %w, i64 16
  %p = getelementptr i8, ptr %w, i64 %pos
  %a = icmp ugt ptr %p, %upper, !annotation !2
  br i1 %a, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: a store between the upper and the lower check could run with
; only the strengthened upper check passed.
; CHECK-LABEL: define void @keep_store_between(
; CHECK: icmp ugt ptr
; CHECK: icmp ult ptr
; CHECK-NOT: safec.idx
define void @keep_store_between(ptr %t, i64 %i, ptr %x) {
  %upper = getelementptr inbounds nuw i8, ptr %t, i64 64
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  %end = getelementptr i8, ptr %p, i64 8
  %u = icmp ugt ptr %end, %upper, !annotation !0
  br i1 %u, label %panic, label %c1
c1:
  store i64 0, ptr %x
  %l = icmp ult ptr %p, %t, !annotation !1
  br i1 %l, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: the lower check's block is also reached from elsewhere, where
; the upper check did not run.
; CHECK-LABEL: define void @keep_side_entry(
; CHECK: icmp ugt ptr
; CHECK: icmp ult ptr
; CHECK-NOT: safec.idx
define void @keep_side_entry(ptr %t, i64 %i, i1 %c) {
  %upper = getelementptr inbounds nuw i8, ptr %t, i64 64
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  %end = getelementptr i8, ptr %p, i64 8
  br i1 %c, label %up, label %c1
up:
  %u = icmp ugt ptr %end, %upper, !annotation !0
  br i1 %u, label %panic, label %c1
c1:
  %l = icmp ult ptr %p, %t, !annotation !1
  br i1 %l, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: compares without the bounds-safety annotation are the program's
; own, not clang's checks.
; CHECK-LABEL: define void @keep_user_compares(
; CHECK: icmp ugt ptr
; CHECK: icmp ugt ptr
; CHECK-NOT: safec.idx
define void @keep_user_compares(ptr %w, i64 %pos) {
  %upper = getelementptr inbounds nuw i8, ptr %w, i64 16
  %p = getelementptr i8, ptr %w, i64 %pos
  %a = icmp ugt ptr %p, %upper
  %b = icmp ugt ptr %w, %p
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; A run-time count in 4-byte units against 8-byte elements: 'i*8 + 8 <= n*4'
; holds when 'i < n >> 1'.
; CHECK-LABEL: define void @scaled_count(
; CHECK: %[[N:.*]] = ashr i64 %n, 1
; CHECK: icmp sge i64 %i, %[[N]]
; CHECK: icmp slt i64 %i, 0
define void @scaled_count(ptr %t, i64 %n, i64 %i) {
  %upper = getelementptr inbounds [4 x i8], ptr %t, i64 %n
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  %end = getelementptr i8, ptr %p, i64 8
  %a = icmp ugt ptr %end, %upper, !annotation !0
  %b = icmp ult ptr %p, %t, !annotation !1
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: a run-time count whose unit does not divide the element size.
; CHECK-LABEL: define void @keep_scale_mismatch(
; CHECK: icmp ugt ptr
; CHECK-NOT: safec.idx
define void @keep_scale_mismatch(ptr %t, i64 %n, i64 %i) {
  %upper = getelementptr inbounds [3 x i8], ptr %t, i64 %n
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  %end = getelementptr i8, ptr %p, i64 8
  %a = icmp ugt ptr %end, %upper, !annotation !0
  %b = icmp ult ptr %p, %t, !annotation !1
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

; Must keep: an access that cannot fit (8 bytes into 4) always traps, and the
; checks are left as they are.
; CHECK-LABEL: define void @keep_never_fits(
; CHECK: icmp ugt ptr
; CHECK-NOT: safec.idx
define void @keep_never_fits(ptr %t, i64 %i) {
  %upper = getelementptr inbounds nuw i8, ptr %t, i64 4
  %p = getelementptr [8 x i8], ptr %t, i64 %i
  %end = getelementptr i8, ptr %p, i64 8
  %a = icmp ugt ptr %end, %upper, !annotation !0
  %b = icmp ult ptr %p, %t, !annotation !1
  %or = or i1 %a, %b
  br i1 %or, label %panic, label %ok
ok:
  call void @use(ptr %p)
  ret void
panic:
  call void @panic(ptr @g1)
  unreachable
}

@g1 = global i8 0
@g2 = global i8 0
@g3 = global i8 0

!0 = !{!"bounds-safety-check-ptr-le-upper-bound"}
!1 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!2 = !{!"bounds-safety-generic"}
