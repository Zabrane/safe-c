; ModuleID = 'stack_const.c'
source_filename = "stack_const.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%struct.S = type { i32, [3 x i32] }
%"__bounds_safety::wide_ptr.bidi_indexable" = type { ptr, ptr, ptr }

@__const.main.a = private unnamed_addr constant [4 x i32] [i32 1, i32 2, i32 3, i32 4], align 4
@.str = private unnamed_addr constant [14 x i8] c"stack_const.c\00", align 1
@.str.1 = private unnamed_addr constant [60 x i8] c"Bounds check failed: indexing above upper bound in 's.b[2]'\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 3, i32 68 }
@0 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@1 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@.str.2 = private unnamed_addr constant [66 x i8] c"Bounds check failed: indexing overflows address space in 's.b[2]'\00", align 1
@safec.check.3 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.2, i32 3, i32 68 }
@.str.4 = private unnamed_addr constant [60 x i8] c"Bounds check failed: indexing below lower bound in 's.b[2]'\00", align 1
@safec.check.5 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.4, i32 3, i32 68 }
@2 = private unnamed_addr constant { i16, i16, [6 x i8] } { i16 0, i16 11, [6 x i8] c"'int'\00" }
@.str.6 = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check.7 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.6, i32 3, i32 68 }
@.str.8 = private unnamed_addr constant [58 x i8] c"Bounds check failed: indexing above upper bound in 'a[3]'\00", align 1
@safec.check.9 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.8, i32 3, i32 78 }
@.str.10 = private unnamed_addr constant [64 x i8] c"Bounds check failed: indexing overflows address space in 'a[3]'\00", align 1
@safec.check.11 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.10, i32 3, i32 78 }
@.str.12 = private unnamed_addr constant [58 x i8] c"Bounds check failed: indexing below lower bound in 'a[3]'\00", align 1
@safec.check.13 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.12, i32 3, i32 78 }
@safec.check.14 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.6, i32 3, i32 78 }
@.str.15 = private unnamed_addr constant [10 x i8] c"%d %d %d\0A\00", align 1, !dbg !0
@.str.16 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer above bounds while casting\00", align 1
@safec.check.17 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.16, i32 3, i32 90 }
@.str.18 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer below bounds while casting\00", align 1
@safec.check.19 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.18, i32 3, i32 90 }
@safec.check.20 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.8, i32 3, i32 104 }
@safec.check.21 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.10, i32 3, i32 104 }
@safec.check.22 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.12, i32 3, i32 104 }
@safec.check.23 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.6, i32 3, i32 104 }
@safec.check.24 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 3, i32 110 }
@safec.check.25 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.2, i32 3, i32 110 }
@safec.check.26 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.4, i32 3, i32 110 }
@safec.check.27 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.6, i32 3, i32 110 }
@__safec_type_differs_or_defined_without_safe_c.main.889BABC64C60F8BF = weak_odr constant i8 0

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @main() #0 !dbg !19 {
entry:
  %retval = alloca i32, align 4
  %a = alloca [4 x i32], align 4
  %s = alloca %struct.S, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  store i32 0, ptr %retval, align 4
    #dbg_declare(ptr %a, !24, !DIExpression(), !28)
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a, ptr align 4 @__const.main.a, i64 16, i1 false), !dbg !28
    #dbg_declare(ptr %s, !29, !DIExpression(), !37)
  call void @llvm.memset.p0.i64(ptr align 4 %s, i8 0, i64 16, i1 false), !dbg !37, !annotation !38
  %a1 = getelementptr inbounds nuw %struct.S, ptr %s, i32 0, i32 0, !dbg !39
  store i32 1, ptr %a1, align 4, !dbg !40
  %b = getelementptr inbounds nuw %struct.S, ptr %s, i32 0, i32 1, !dbg !41
  %arraydecay = getelementptr inbounds [3 x i32], ptr %b, i64 0, i64 0, !dbg !42
  %upper = getelementptr inbounds i32, ptr %arraydecay, i64 3, !dbg !42
  %arrayidx = getelementptr i32, ptr %arraydecay, i64 2, !dbg !42
  %0 = getelementptr i32, ptr %arrayidx, i64 1, !dbg !42, !annotation !43
  %1 = icmp ule ptr %0, %upper, !dbg !42, !annotation !43
  br i1 %1, label %cont, label %safec.panic, !dbg !42, !prof !44, !annotation !43

cont:                                             ; preds = %entry
  %2 = icmp ule ptr %arrayidx, %0, !dbg !42, !annotation !43
  br i1 %2, label %cont2, label %safec.panic, !dbg !42, !prof !44, !annotation !43

cont2:                                            ; preds = %cont
  %3 = icmp uge ptr %arrayidx, %arraydecay, !dbg !42, !annotation !45
  br i1 %3, label %cont3, label %safec.panic, !dbg !42, !prof !44, !annotation !45

cont3:                                            ; preds = %cont2
  %4 = icmp ne ptr %arrayidx, null, !dbg !42, !nosanitize !23
  br i1 %4, label %cont4, label %safec.panic, !dbg !42, !prof !44, !nosanitize !23

cont4:                                            ; preds = %cont3
  store i32 5, ptr %arrayidx, align 4, !dbg !42
  %arraydecay5 = getelementptr inbounds [4 x i32], ptr %a, i64 0, i64 0, !dbg !46
  %upper6 = getelementptr inbounds i32, ptr %arraydecay5, i64 4, !dbg !46
  %arrayidx7 = getelementptr i32, ptr %arraydecay5, i64 3, !dbg !46
  %5 = getelementptr i32, ptr %arrayidx7, i64 1, !dbg !46, !annotation !43
  %6 = icmp ule ptr %5, %upper6, !dbg !46, !annotation !43
  br i1 %6, label %cont8, label %safec.panic, !dbg !46, !prof !44, !annotation !43

cont8:                                            ; preds = %cont4
  %7 = icmp ule ptr %arrayidx7, %5, !dbg !46, !annotation !43
  br i1 %7, label %cont9, label %safec.panic, !dbg !46, !prof !44, !annotation !43

cont9:                                            ; preds = %cont8
  %8 = icmp uge ptr %arrayidx7, %arraydecay5, !dbg !46, !annotation !45
  br i1 %8, label %cont10, label %safec.panic, !dbg !46, !prof !44, !annotation !45

cont10:                                           ; preds = %cont9
  %9 = icmp ne ptr %arrayidx7, null, !dbg !46, !nosanitize !23
  br i1 %9, label %cont11, label %safec.panic, !dbg !46, !prof !44, !nosanitize !23

cont11:                                           ; preds = %cont10
  store i32 7, ptr %arrayidx7, align 4, !dbg !46
  %10 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !47
  store ptr @.str.15, ptr %10, align 8, !dbg !47
  %11 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !47
  store ptr getelementptr inbounds nuw (i8, ptr @.str.15, i64 10), ptr %11, align 8, !dbg !47
  %12 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !47
  store ptr @.str.15, ptr %12, align 8, !dbg !47
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !47
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !47
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !47
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !47
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !47
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !47
  %13 = icmp ne ptr %wide_ptr.ptr, null, !dbg !47, !annotation !48
  br i1 %13, label %boundscheck.notnull, label %boundscheck.null, !dbg !47, !annotation !48

boundscheck.notnull:                              ; preds = %cont11
  %14 = icmp ult ptr %wide_ptr.ptr, %wide_ptr.ub, !dbg !47, !annotation !49
  br i1 %14, label %cont12, label %safec.panic, !dbg !47, !prof !44, !annotation !49

cont12:                                           ; preds = %boundscheck.notnull
  %15 = icmp uge ptr %wide_ptr.ptr, %wide_ptr.lb, !dbg !47, !annotation !45
  br i1 %15, label %cont13, label %safec.panic, !dbg !47, !prof !44, !annotation !45

cont13:                                           ; preds = %cont12
  br label %boundscheck.null, !dbg !47

boundscheck.null:                                 ; preds = %cont13, %cont11
  %arraydecay14 = getelementptr inbounds [4 x i32], ptr %a, i64 0, i64 0, !dbg !50
  %upper15 = getelementptr inbounds i32, ptr %arraydecay14, i64 4, !dbg !50
  %arrayidx16 = getelementptr i32, ptr %arraydecay14, i64 3, !dbg !50
  %16 = getelementptr i32, ptr %arrayidx16, i64 1, !dbg !50, !annotation !43
  %17 = icmp ule ptr %16, %upper15, !dbg !50, !annotation !43
  br i1 %17, label %cont17, label %safec.panic, !dbg !50, !prof !44, !annotation !43

cont17:                                           ; preds = %boundscheck.null
  %18 = icmp ule ptr %arrayidx16, %16, !dbg !50, !annotation !43
  br i1 %18, label %cont18, label %safec.panic, !dbg !50, !prof !44, !annotation !43

cont18:                                           ; preds = %cont17
  %19 = icmp uge ptr %arrayidx16, %arraydecay14, !dbg !50, !annotation !45
  br i1 %19, label %cont19, label %safec.panic, !dbg !50, !prof !44, !annotation !45

cont19:                                           ; preds = %cont18
  %20 = icmp ne ptr %arrayidx16, null, !dbg !50, !nosanitize !23
  br i1 %20, label %cont20, label %safec.panic, !dbg !50, !prof !44, !nosanitize !23

cont20:                                           ; preds = %cont19
  %21 = load i32, ptr %arrayidx16, align 4, !dbg !50
  %b21 = getelementptr inbounds nuw %struct.S, ptr %s, i32 0, i32 1, !dbg !51
  %arraydecay22 = getelementptr inbounds [3 x i32], ptr %b21, i64 0, i64 0, !dbg !52
  %upper23 = getelementptr inbounds i32, ptr %arraydecay22, i64 3, !dbg !52
  %arrayidx24 = getelementptr i32, ptr %arraydecay22, i64 2, !dbg !52
  %22 = getelementptr i32, ptr %arrayidx24, i64 1, !dbg !52, !annotation !43
  %23 = icmp ule ptr %22, %upper23, !dbg !52, !annotation !43
  br i1 %23, label %cont25, label %safec.panic, !dbg !52, !prof !44, !annotation !43

cont25:                                           ; preds = %cont20
  %24 = icmp ule ptr %arrayidx24, %22, !dbg !52, !annotation !43
  br i1 %24, label %cont26, label %safec.panic, !dbg !52, !prof !44, !annotation !43

cont26:                                           ; preds = %cont25
  %25 = icmp uge ptr %arrayidx24, %arraydecay22, !dbg !52, !annotation !45
  br i1 %25, label %cont27, label %safec.panic, !dbg !52, !prof !44, !annotation !45

cont27:                                           ; preds = %cont26
  %26 = icmp ne ptr %arrayidx24, null, !dbg !52, !nosanitize !23
  br i1 %26, label %cont28, label %safec.panic, !dbg !52, !prof !44, !nosanitize !23

cont28:                                           ; preds = %cont27
  %27 = load i32, ptr %arrayidx24, align 4, !dbg !52
  %a29 = getelementptr inbounds nuw %struct.S, ptr %s, i32 0, i32 0, !dbg !53
  %28 = load i32, ptr %a29, align 4, !dbg !53
  %call = call i32 (ptr, ...) @printf(ptr noundef %wide_ptr.ptr, i32 noundef %21, i32 noundef %27, i32 noundef %28), !dbg !54
  ret i32 0, !dbg !55

safec.panic:                                      ; preds = %cont27, %cont26, %cont25, %cont20, %cont19, %cont18, %cont17, %boundscheck.null, %cont12, %boundscheck.notnull, %cont10, %cont9, %cont8, %cont4, %cont3, %cont2, %cont, %entry
  %safec.check = phi ptr [ @safec.check, %entry ], [ @safec.check.3, %cont ], [ @safec.check.5, %cont2 ], [ @safec.check.7, %cont3 ], [ @safec.check.9, %cont4 ], [ @safec.check.11, %cont8 ], [ @safec.check.13, %cont9 ], [ @safec.check.14, %cont10 ], [ @safec.check.17, %boundscheck.notnull ], [ @safec.check.19, %cont12 ], [ @safec.check.20, %boundscheck.null ], [ @safec.check.21, %cont17 ], [ @safec.check.22, %cont18 ], [ @safec.check.23, %cont19 ], [ @safec.check.24, %cont20 ], [ @safec.check.25, %cont25 ], [ @safec.check.26, %cont26 ], [ @safec.check.27, %cont27 ]
  call void @__safec_panic_at(ptr %safec.check) #6, !dbg !56
  unreachable
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #2

; Function Attrs: cold noinline noreturn nounwind
define linkonce_odr hidden void @__safec_panic_at(ptr %0) #3 {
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
  call void @llvm.trap() #7
  unreachable
}

declare i32 @fflush(ptr)

declare i32 @dprintf(i32, ptr, ...)

; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
declare void @llvm.trap() #4

declare i32 @printf(ptr noundef, ...) #5

attributes #0 = { noinline nounwind optnone ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: write) }
attributes #3 = { cold noinline noreturn nounwind }
attributes #4 = { cold noreturn nounwind memory(inaccessiblemem: write) }
attributes #5 = { "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #6 = { noreturn nounwind }
attributes #7 = { noreturn }

!llvm.module.flags = !{!8, !9, !10, !11, !12, !13, !14, !15}
!llvm.dbg.cu = !{!16}
!llvm.ident = !{!18}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 3, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "stack_const.c", directory: "", checksumkind: CSK_MD5, checksum: "0a0046bd4ac5ba5e923a7fbed66ac605")
!3 = !DICompositeType(tag: DW_TAG_array_type, baseType: !4, size: 80, elements: !6)
!4 = !DIDerivedType(tag: DW_TAG_const_type, baseType: !5)
!5 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!6 = !{!7}
!7 = !DISubrange(count: 10)
!8 = !{i32 2, !"SDK Version", [2 x i32] [i32 27, i32 0]}
!9 = !{i32 7, !"Dwarf Version", i32 5}
!10 = !{i32 2, !"Debug Info Version", i32 3}
!11 = !{i32 2, !"debugger-tuning", !"lldb"}
!12 = !{i32 4, !"probe-stack", !"inline-asm"}
!13 = !{i32 8, !"PIC Level", i32 2}
!14 = !{i32 7, !"uwtable", i32 1}
!15 = !{i32 7, !"frame-pointer", i32 4}
!16 = distinct !DICompileUnit(language: DW_LANG_C11, file: !2, producer: "clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 6b917858fbd64956ecf2a69758d93dc4d072ca0f)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, globals: !17, splitDebugInlining: false, nameTableKind: Apple, sysroot: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk", sdk: "MacOSX.sdk")
!17 = !{!0}
!18 = !{!"clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 6b917858fbd64956ecf2a69758d93dc4d072ca0f)"}
!19 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 3, type: !20, scopeLine: 3, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !16, retainedNodes: !23)
!20 = !DISubroutineType(types: !21)
!21 = !{!22}
!22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!23 = !{}
!24 = !DILocalVariable(name: "a", scope: !19, file: !2, line: 3, type: !25)
!25 = !DICompositeType(tag: DW_TAG_array_type, baseType: !22, size: 128, elements: !26)
!26 = !{!27}
!27 = !DISubrange(count: 4)
!28 = !DILocation(line: 3, column: 22, scope: !19)
!29 = !DILocalVariable(name: "s", scope: !19, file: !2, line: 3, type: !30)
!30 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "S", file: !2, line: 2, size: 128, elements: !31)
!31 = !{!32, !33}
!32 = !DIDerivedType(tag: DW_TAG_member, name: "a", scope: !30, file: !2, line: 2, baseType: !22, size: 32)
!33 = !DIDerivedType(tag: DW_TAG_member, name: "b", scope: !30, file: !2, line: 2, baseType: !34, size: 96, offset: 32)
!34 = !DICompositeType(tag: DW_TAG_array_type, baseType: !22, size: 96, elements: !35)
!35 = !{!36}
!36 = !DISubrange(count: 3)
!37 = !DILocation(line: 3, column: 49, scope: !19)
!38 = !{!"auto-init"}
!39 = !DILocation(line: 3, column: 54, scope: !19)
!40 = !DILocation(line: 3, column: 56, scope: !19)
!41 = !DILocation(line: 3, column: 63, scope: !19)
!42 = !DILocation(line: 3, column: 68, scope: !19)
!43 = !{!"bounds-safety-check-ptr-le-upper-bound"}
!44 = !{!"branch_weights", i32 1048575, i32 1}
!45 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!46 = !DILocation(line: 3, column: 78, scope: !19)
!47 = !DILocation(line: 3, column: 90, scope: !19)
!48 = !{!"bounds-safety-check-ptr-neq-null"}
!49 = !{!"bounds-safety-check-ptr-lt-upper-bound"}
!50 = !DILocation(line: 3, column: 104, scope: !19)
!51 = !DILocation(line: 3, column: 112, scope: !19)
!52 = !DILocation(line: 3, column: 110, scope: !19)
!53 = !DILocation(line: 3, column: 120, scope: !19)
!54 = !DILocation(line: 3, column: 83, scope: !19)
!55 = !DILocation(line: 3, column: 124, scope: !19)
!56 = !DILocation(line: 0, scope: !19)
