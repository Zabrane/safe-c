; ModuleID = 'idx_param.c'
source_filename = "idx_param.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%"__bounds_safety::wide_ptr.bidi_indexable" = type { ptr, ptr, ptr }
%"__bounds_safety::wide_ptr.bidi_indexable.0" = type { ptr, ptr, ptr }
%"__bounds_safety::wide_ptr.bidi_indexable.1" = type { ptr, ptr, ptr }

@__const.main.a = private unnamed_addr constant [4 x i32] [i32 1, i32 2, i32 3, i32 4], align 4
@.str = private unnamed_addr constant [12 x i8] c"idx_param.c\00", align 1
@.str.1 = private unnamed_addr constant [20 x i8] c"Bounds check failed\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 4, i32 40 }
@0 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@1 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@.str.2 = private unnamed_addr constant [4 x i8] c"%d\0A\00", align 1, !dbg !0
@.str.3 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer above bounds while casting\00", align 1
@safec.check.4 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.3, i32 4, i32 64 }
@.str.5 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer below bounds while casting\00", align 1
@safec.check.6 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.5, i32 4, i32 64 }
@safec.check.7 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 4, i32 72 }
@.str.8 = private unnamed_addr constant [58 x i8] c"Bounds check failed: indexing above upper bound in 'a[i]'\00", align 1
@safec.check.9 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.8, i32 3, i32 69 }
@.str.10 = private unnamed_addr constant [64 x i8] c"Bounds check failed: indexing overflows address space in 'a[i]'\00", align 1
@safec.check.11 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.10, i32 3, i32 69 }
@.str.12 = private unnamed_addr constant [58 x i8] c"Bounds check failed: indexing below lower bound in 'a[i]'\00", align 1
@safec.check.13 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.12, i32 3, i32 69 }
@2 = private unnamed_addr constant { i16, i16, [6 x i8] } { i16 0, i16 11, [6 x i8] c"'int'\00" }
@.str.14 = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check.15 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.14, i32 3, i32 69 }
@safec.check.16 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.8, i32 2, i32 69 }
@safec.check.17 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.10, i32 2, i32 69 }
@safec.check.18 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.12, i32 2, i32 69 }
@3 = private unnamed_addr constant { i16, i16, [12 x i8] } { i16 0, i16 11, [12 x i8] c"'const int'\00" }
@safec.check.19 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.14, i32 2, i32 69 }
@__safec_type_differs_or_defined_without_safe_c.main.889BABC64C60F8BF = weak_odr constant i8 0

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @main() #0 !dbg !19 {
entry:
  %retval = alloca i32, align 4
  %a = alloca [4 x i32], align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  %agg-temp1 = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  %agg-temp2 = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %agg-temp11 = alloca %"__bounds_safety::wide_ptr.bidi_indexable.1", align 8
  %agg-temp15 = alloca %"__bounds_safety::wide_ptr.bidi_indexable.1", align 8
  store i32 0, ptr %retval, align 4
    #dbg_declare(ptr %a, !24, !DIExpression(), !26)
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a, ptr align 4 @__const.main.a, i64 16, i1 false), !dbg !26
  %arraydecay = getelementptr inbounds [4 x i32], ptr %a, i64 0, i64 0, !dbg !27
  %upper = getelementptr inbounds i32, ptr %arraydecay, i64 4, !dbg !27
  %0 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !27
  store ptr %arraydecay, ptr %0, align 8, !dbg !27
  %1 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !27
  store ptr %upper, ptr %1, align 8, !dbg !27
  %2 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !27
  store ptr %arraydecay, ptr %2, align 8, !dbg !27
  br i1 true, label %cont, label %safec.panic, !dbg !28, !prof !29, !annotation !30

cont:                                             ; preds = %entry
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg-temp1, ptr align 8 %agg-temp, i64 24, i1 false), !dbg !27
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp1, i32 0, i32 0, !dbg !27
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !27
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp1, i32 0, i32 1, !dbg !27
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !27
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp1, i32 0, i32 2, !dbg !27
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !27
  call void @put(i32 noundef 4, ptr noundef %wide_ptr.ptr, i32 noundef 2, i32 noundef 9), !dbg !28
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 0, !dbg !31
  store ptr @.str.2, ptr %3, align 8, !dbg !31
  %4 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 1, !dbg !31
  store ptr getelementptr inbounds nuw (i8, ptr @.str.2, i64 4), ptr %4, align 8, !dbg !31
  %5 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 2, !dbg !31
  store ptr @.str.2, ptr %5, align 8, !dbg !31
  %wide_ptr.ptr.addr3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 0, !dbg !31
  %wide_ptr.ptr4 = load ptr, ptr %wide_ptr.ptr.addr3, align 8, !dbg !31
  %wide_ptr.ub.addr5 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 1, !dbg !31
  %wide_ptr.ub6 = load ptr, ptr %wide_ptr.ub.addr5, align 8, !dbg !31
  %wide_ptr.lb.addr7 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 2, !dbg !31
  %wide_ptr.lb8 = load ptr, ptr %wide_ptr.lb.addr7, align 8, !dbg !31
  %6 = icmp ne ptr %wide_ptr.ptr4, null, !dbg !31, !annotation !32
  br i1 %6, label %boundscheck.notnull, label %boundscheck.null, !dbg !31, !annotation !32

boundscheck.notnull:                              ; preds = %cont
  %7 = icmp ult ptr %wide_ptr.ptr4, %wide_ptr.ub6, !dbg !31, !annotation !33
  br i1 %7, label %cont9, label %safec.panic, !dbg !31, !prof !29, !annotation !33

cont9:                                            ; preds = %boundscheck.notnull
  %8 = icmp uge ptr %wide_ptr.ptr4, %wide_ptr.lb8, !dbg !31, !annotation !34
  br i1 %8, label %cont10, label %safec.panic, !dbg !31, !prof !29, !annotation !34

cont10:                                           ; preds = %cont9
  br label %boundscheck.null, !dbg !31

boundscheck.null:                                 ; preds = %cont10, %cont
  %arraydecay12 = getelementptr inbounds [4 x i32], ptr %a, i64 0, i64 0, !dbg !35
  %upper13 = getelementptr inbounds i32, ptr %arraydecay12, i64 4, !dbg !35
  %9 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp11, i32 0, i32 0, !dbg !35
  store ptr %arraydecay12, ptr %9, align 8, !dbg !35
  %10 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp11, i32 0, i32 1, !dbg !35
  store ptr %upper13, ptr %10, align 8, !dbg !35
  %11 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp11, i32 0, i32 2, !dbg !35
  store ptr %arraydecay12, ptr %11, align 8, !dbg !35
  br i1 true, label %cont14, label %safec.panic, !dbg !36, !prof !29, !annotation !30

cont14:                                           ; preds = %boundscheck.null
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg-temp15, ptr align 8 %agg-temp11, i64 24, i1 false), !dbg !35
  %wide_ptr.ptr.addr16 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp15, i32 0, i32 0, !dbg !35
  %wide_ptr.ptr17 = load ptr, ptr %wide_ptr.ptr.addr16, align 8, !dbg !35
  %wide_ptr.ub.addr18 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp15, i32 0, i32 1, !dbg !35
  %wide_ptr.ub19 = load ptr, ptr %wide_ptr.ub.addr18, align 8, !dbg !35
  %wide_ptr.lb.addr20 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp15, i32 0, i32 2, !dbg !35
  %wide_ptr.lb21 = load ptr, ptr %wide_ptr.lb.addr20, align 8, !dbg !35
  %call = call i32 @get(i32 noundef 4, ptr noundef %wide_ptr.ptr17, i32 noundef 2), !dbg !36
  %call22 = call i32 (ptr, ...) @printf(ptr noundef %wide_ptr.ptr4, i32 noundef %call), !dbg !37
  ret i32 0, !dbg !38

safec.panic:                                      ; preds = %boundscheck.null, %cont9, %boundscheck.notnull, %entry
  %safec.check = phi ptr [ @safec.check, %entry ], [ @safec.check.4, %boundscheck.notnull ], [ @safec.check.6, %cont9 ], [ @safec.check.7, %boundscheck.null ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !39
  unreachable
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

; Function Attrs: cold noinline noreturn nounwind
define linkonce_odr hidden void @__safec_panic_at(ptr %0) #2 {
  %2 = getelementptr inbounds nuw i8, ptr %0, i64 0
  %3 = load ptr, ptr %2, align 8
  %4 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %5 = load ptr, ptr %4, align 8
  %6 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %7 = load i32, ptr %6, align 4
  %8 = getelementptr inbounds nuw i8, ptr %0, i64 20
  %9 = load i32, ptr %8, align 4
  %10 = call i32 @fflush(ptr null)
  %11 = icmp ne i32 %7, 0
  br i1 %11, label %at, label %in

at:                                               ; preds = %1
  %12 = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @0, ptr %3, i32 %7, i32 %9, ptr %5)
  br label %stop

in:                                               ; preds = %1
  %13 = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @1, ptr %3, ptr %5)
  br label %stop

stop:                                             ; preds = %in, %at
  call void @llvm.trap() #6
  unreachable
}

declare i32 @fflush(ptr)

declare i32 @dprintf(i32, ptr, ...)

; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
declare void @llvm.trap() #3

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define internal void @put(i32 noundef %n, ptr noundef %a, i32 noundef %i, i32 noundef %v) #0 !dbg !40 {
entry:
  %n.addr = alloca i32, align 4
  %a.addr = alloca ptr, align 8
  %i.addr = alloca i32, align 4
  %v.addr = alloca i32, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  store i32 %n, ptr %n.addr, align 4
    #dbg_declare(ptr %n.addr, !45, !DIExpression(), !46)
  store ptr %a, ptr %a.addr, align 8
    #dbg_declare(ptr %a.addr, !47, !DIExpression(), !48)
  store i32 %i, ptr %i.addr, align 4
    #dbg_declare(ptr %i.addr, !49, !DIExpression(), !50)
  store i32 %v, ptr %v.addr, align 4
    #dbg_declare(ptr %v.addr, !51, !DIExpression(), !52)
  %0 = load i32, ptr %v.addr, align 4, !dbg !53
  %1 = load ptr, ptr %a.addr, align 8, !dbg !54
  %2 = load i32, ptr %n.addr, align 4, !dbg !55
  %idx.ext = sext i32 %2 to i64, !dbg !54
  %add.ptr = getelementptr inbounds i32, ptr %1, i64 %idx.ext, !dbg !54
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !54
  store ptr %1, ptr %3, align 8, !dbg !54
  %4 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !54
  store ptr %add.ptr, ptr %4, align 8, !dbg !54
  %5 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !54
  store ptr %1, ptr %5, align 8, !dbg !54
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !56
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !56
  %6 = load i32, ptr %i.addr, align 4, !dbg !57
  %idxprom = sext i32 %6 to i64, !dbg !56
  %arrayidx = getelementptr i32, ptr %wide_ptr.ptr, i64 %idxprom, !dbg !56
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !56
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !56
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !56
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !56
  %7 = getelementptr i32, ptr %arrayidx, i64 1, !dbg !56, !annotation !58
  %8 = icmp ule ptr %7, %wide_ptr.ub, !dbg !56, !annotation !58
  br i1 %8, label %cont, label %safec.panic, !dbg !56, !prof !29, !annotation !58

cont:                                             ; preds = %entry
  %9 = icmp ule ptr %arrayidx, %7, !dbg !56, !annotation !58
  br i1 %9, label %cont1, label %safec.panic, !dbg !56, !prof !29, !annotation !58

cont1:                                            ; preds = %cont
  %10 = icmp uge ptr %arrayidx, %wide_ptr.lb, !dbg !56, !annotation !34
  br i1 %10, label %cont2, label %safec.panic, !dbg !56, !prof !29, !annotation !34

cont2:                                            ; preds = %cont1
  %11 = icmp ne ptr %arrayidx, null, !dbg !56, !nosanitize !23
  br i1 %11, label %cont3, label %safec.panic, !dbg !56, !prof !29, !nosanitize !23

cont3:                                            ; preds = %cont2
  store i32 %0, ptr %arrayidx, align 4, !dbg !56
  ret void, !dbg !59

safec.panic:                                      ; preds = %cont2, %cont1, %cont, %entry
  %safec.check = phi ptr [ @safec.check.9, %entry ], [ @safec.check.11, %cont ], [ @safec.check.13, %cont1 ], [ @safec.check.15, %cont2 ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !60
  unreachable
}

declare i32 @printf(ptr noundef, ...) #4

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define internal i32 @get(i32 noundef %n, ptr noundef %a, i32 noundef %i) #0 !dbg !61 {
entry:
  %n.addr = alloca i32, align 4
  %a.addr = alloca ptr, align 8
  %i.addr = alloca i32, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable.1", align 8
  store i32 %n, ptr %n.addr, align 4
    #dbg_declare(ptr %n.addr, !67, !DIExpression(), !68)
  store ptr %a, ptr %a.addr, align 8
    #dbg_declare(ptr %a.addr, !69, !DIExpression(), !70)
  store i32 %i, ptr %i.addr, align 4
    #dbg_declare(ptr %i.addr, !71, !DIExpression(), !72)
  %0 = load ptr, ptr %a.addr, align 8, !dbg !73
  %1 = load i32, ptr %n.addr, align 4, !dbg !74
  %idx.ext = sext i32 %1 to i64, !dbg !73
  %add.ptr = getelementptr inbounds i32, ptr %0, i64 %idx.ext, !dbg !73
  %2 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp, i32 0, i32 0, !dbg !73
  store ptr %0, ptr %2, align 8, !dbg !73
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp, i32 0, i32 1, !dbg !73
  store ptr %add.ptr, ptr %3, align 8, !dbg !73
  %4 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp, i32 0, i32 2, !dbg !73
  store ptr %0, ptr %4, align 8, !dbg !73
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp, i32 0, i32 0, !dbg !73
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !73
  %5 = load i32, ptr %i.addr, align 4, !dbg !75
  %idxprom = sext i32 %5 to i64, !dbg !73
  %arrayidx = getelementptr i32, ptr %wide_ptr.ptr, i64 %idxprom, !dbg !73
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp, i32 0, i32 1, !dbg !73
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !73
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.1", ptr %agg-temp, i32 0, i32 2, !dbg !73
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !73
  %6 = getelementptr i32, ptr %arrayidx, i64 1, !dbg !73, !annotation !58
  %7 = icmp ule ptr %6, %wide_ptr.lb, !dbg !73, !annotation !58
  br i1 %7, label %cont, label %safec.panic, !dbg !73, !prof !29, !annotation !58

cont:                                             ; preds = %entry
  %8 = icmp ule ptr %arrayidx, %6, !dbg !73, !annotation !58
  br i1 %8, label %cont1, label %safec.panic, !dbg !73, !prof !29, !annotation !58

cont1:                                            ; preds = %cont
  %9 = icmp uge ptr %arrayidx, %wide_ptr.lb, !dbg !73, !annotation !34
  br i1 %9, label %cont2, label %safec.panic, !dbg !73, !prof !29, !annotation !34

cont2:                                            ; preds = %cont1
  %10 = icmp ne ptr %arrayidx, null, !dbg !73, !nosanitize !23
  br i1 %10, label %cont3, label %safec.panic, !dbg !73, !prof !29, !nosanitize !23

cont3:                                            ; preds = %cont2
  %11 = load i32, ptr %arrayidx, align 4, !dbg !73
  ret i32 %11, !dbg !76

safec.panic:                                      ; preds = %cont2, %cont1, %cont, %entry
  %safec.check = phi ptr [ @safec.check.16, %entry ], [ @safec.check.17, %cont ], [ @safec.check.18, %cont1 ], [ @safec.check.19, %cont2 ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !77
  unreachable
}

attributes #0 = { noinline nounwind optnone ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { cold noinline noreturn nounwind }
attributes #3 = { cold noreturn nounwind memory(inaccessiblemem: write) }
attributes #4 = { "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #5 = { noreturn nounwind }
attributes #6 = { noreturn }

!llvm.module.flags = !{!8, !9, !10, !11, !12, !13, !14, !15}
!llvm.dbg.cu = !{!16}
!llvm.ident = !{!18}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 4, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "idx_param.c", directory: "", checksumkind: CSK_MD5, checksum: "160e6a79e06662726f1474c168e93916")
!3 = !DICompositeType(tag: DW_TAG_array_type, baseType: !4, size: 32, elements: !6)
!4 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !5)
!5 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!6 = !{!7}
!7 = !DISubrange(count: 4)
!8 = !{i32 2, !"SDK Version", [2 x i32] [i32 27, i32 0]}
!9 = !{i32 7, !"Dwarf Version", i32 5}
!10 = !{i32 2, !"Debug Info Version", i32 3}
!11 = !{i32 2, !"debugger-tuning", !"lldb"}
!12 = !{i32 4, !"probe-stack", !"inline-asm"}
!13 = !{i32 8, !"PIC Level", i32 2}
!14 = !{i32 7, !"uwtable", i32 1}
!15 = !{i32 7, !"frame-pointer", i32 4}
!16 = distinct !DICompileUnit(language: DW_LANG_C11, file: !2, producer: "clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 654a76c28663910ace47bdc678755a5ad0b94d0f)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, globals: !17, splitDebugInlining: false, nameTableKind: Apple, sysroot: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk", sdk: "MacOSX.sdk")
!17 = !{!0}
!18 = !{!"clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 654a76c28663910ace47bdc678755a5ad0b94d0f)"}
!19 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 4, type: !20, scopeLine: 4, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !16, retainedNodes: !23)
!20 = !DISubroutineType(types: !21)
!21 = !{!22}
!22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!23 = !{}
!24 = !DILocalVariable(name: "a", scope: !19, file: !2, line: 4, type: !25)
!25 = !DICompositeType(tag: DW_TAG_array_type, baseType: !22, size: 128, elements: !6)
!26 = !DILocation(line: 4, column: 22, scope: !19)
!27 = !DILocation(line: 4, column: 47, scope: !19)
!28 = !DILocation(line: 4, column: 40, scope: !19)
!29 = !{!"branch_weights", i32 1048575, i32 1}
!30 = !{!"bounds-safety-generic"}
!31 = !DILocation(line: 4, column: 64, scope: !19)
!32 = !{!"bounds-safety-check-ptr-neq-null"}
!33 = !{!"bounds-safety-check-ptr-lt-upper-bound"}
!34 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!35 = !DILocation(line: 4, column: 79, scope: !19)
!36 = !DILocation(line: 4, column: 72, scope: !19)
!37 = !DILocation(line: 4, column: 57, scope: !19)
!38 = !DILocation(line: 4, column: 87, scope: !19)
!39 = !DILocation(line: 0, scope: !19)
!40 = distinct !DISubprogram(name: "put", scope: !2, file: !2, line: 3, type: !41, scopeLine: 3, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !16, retainedNodes: !23)
!41 = !DISubroutineType(types: !42)
!42 = !{null, !22, !43, !22, !22}
!43 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::n", scope: !2, file: !2, baseType: !44)
!44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !22, size: 64)
!45 = !DILocalVariable(name: "n", arg: 1, scope: !40, file: !2, line: 3, type: !22)
!46 = !DILocation(line: 3, column: 21, scope: !40)
!47 = !DILocalVariable(name: "a", arg: 2, scope: !40, file: !2, line: 3, type: !43)
!48 = !DILocation(line: 3, column: 45, scope: !40)
!49 = !DILocalVariable(name: "i", arg: 3, scope: !40, file: !2, line: 3, type: !22)
!50 = !DILocation(line: 3, column: 52, scope: !40)
!51 = !DILocalVariable(name: "v", arg: 4, scope: !40, file: !2, line: 3, type: !22)
!52 = !DILocation(line: 3, column: 59, scope: !40)
!53 = !DILocation(line: 3, column: 71, scope: !40)
!54 = !DILocation(line: 3, column: 64, scope: !40)
!55 = !DILocation(line: 3, column: 42, scope: !40)
!56 = !DILocation(line: 3, column: 69, scope: !40)
!57 = !DILocation(line: 3, column: 66, scope: !40)
!58 = !{!"bounds-safety-check-ptr-le-upper-bound"}
!59 = !DILocation(line: 3, column: 74, scope: !40)
!60 = !DILocation(line: 0, scope: !40)
!61 = distinct !DISubprogram(name: "get", scope: !2, file: !2, line: 2, type: !62, scopeLine: 2, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !16, retainedNodes: !23)
!62 = !DISubroutineType(types: !63)
!63 = !{!22, !22, !64, !22}
!64 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::n", scope: !2, file: !2, baseType: !65)
!65 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !66, size: 64)
!66 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !22)
!67 = !DILocalVariable(name: "n", arg: 1, scope: !61, file: !2, line: 2, type: !22)
!68 = !DILocation(line: 2, column: 20, scope: !61)
!69 = !DILocalVariable(name: "a", arg: 2, scope: !61, file: !2, line: 2, type: !64)
!70 = !DILocation(line: 2, column: 50, scope: !61)
!71 = !DILocalVariable(name: "i", arg: 3, scope: !61, file: !2, line: 2, type: !22)
!72 = !DILocation(line: 2, column: 57, scope: !61)
!73 = !DILocation(line: 2, column: 69, scope: !61)
!74 = !DILocation(line: 2, column: 47, scope: !61)
!75 = !DILocation(line: 2, column: 71, scope: !61)
!76 = !DILocation(line: 2, column: 62, scope: !61)
!77 = !DILocation(line: 0, scope: !61)
