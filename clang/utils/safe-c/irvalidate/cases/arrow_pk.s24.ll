; ModuleID = 'arrow_pk.c'
source_filename = "arrow_pk.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%struct.P = type { i32, i32 }
%"__bounds_safety::wide_ptr.bidi_indexable" = type { ptr, ptr, ptr }
%"__bounds_safety::wide_ptr.bidi_indexable.0" = type { ptr, ptr, ptr }

@__const.main.a = private unnamed_addr constant [2 x %struct.P] [%struct.P { i32 1, i32 2 }, %struct.P { i32 3, i32 4 }], align 4
@.str = private unnamed_addr constant [4 x i8] c"%d\0A\00", align 1, !dbg !0
@.str.1 = private unnamed_addr constant [11 x i8] c"arrow_pk.c\00", align 1
@.str.2 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer above bounds while casting\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.2, i32 4, i32 56 }
@0 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@1 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@.str.3 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer below bounds while casting\00", align 1
@safec.check.4 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.3, i32 4, i32 56 }
@.str.5 = private unnamed_addr constant [20 x i8] c"Bounds check failed\00", align 1
@safec.check.6 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.5, i32 4, i32 64 }
@.str.7 = private unnamed_addr constant [48 x i8] c"Bounds check failed: Dereferencing above bounds\00", align 1
@safec.check.8 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.7, i32 3, i32 77 }
@.str.9 = private unnamed_addr constant [48 x i8] c"Bounds check failed: Dereferencing below bounds\00", align 1
@safec.check.10 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.9, i32 3, i32 77 }
@2 = private unnamed_addr constant { i16, i16, [11 x i8] } { i16 -1, i16 0, [11 x i8] c"'struct P'\00" }
@.str.11 = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check.12 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.11, i32 3, i32 77 }
@3 = private unnamed_addr constant { i16, i16, [6 x i8] } { i16 0, i16 11, [6 x i8] c"'int'\00" }
@safec.check.13 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str.1, ptr @.str.11, i32 3, i32 77 }
@__safec_type_differs_or_defined_without_safe_c.main.889BABC64C60F8BF = weak_odr constant i8 0

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @main() #0 !dbg !19 {
entry:
  %retval = alloca i32, align 4
  %a = alloca [2 x %struct.P], align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  %agg-temp2 = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %agg-temp4 = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  store i32 0, ptr %retval, align 4
    #dbg_declare(ptr %a, !24, !DIExpression(), !32)
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a, ptr align 4 @__const.main.a, i64 16, i1 false), !dbg !32
  %0 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !33
  store ptr @.str, ptr %0, align 8, !dbg !33
  %1 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !33
  store ptr getelementptr inbounds nuw (i8, ptr @.str, i64 4), ptr %1, align 8, !dbg !33
  %2 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !33
  store ptr @.str, ptr %2, align 8, !dbg !33
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !33
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !33
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !33
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !33
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !33
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !33
  %3 = icmp ne ptr %wide_ptr.ptr, null, !dbg !33, !annotation !34
  br i1 %3, label %boundscheck.notnull, label %boundscheck.null, !dbg !33, !annotation !34

boundscheck.notnull:                              ; preds = %entry
  %4 = icmp ult ptr %wide_ptr.ptr, %wide_ptr.ub, !dbg !33, !annotation !35
  br i1 %4, label %cont, label %safec.panic, !dbg !33, !prof !36, !annotation !35

cont:                                             ; preds = %boundscheck.notnull
  %5 = icmp uge ptr %wide_ptr.ptr, %wide_ptr.lb, !dbg !33, !annotation !37
  br i1 %5, label %cont1, label %safec.panic, !dbg !33, !prof !36, !annotation !37

cont1:                                            ; preds = %cont
  br label %boundscheck.null, !dbg !33

boundscheck.null:                                 ; preds = %cont1, %entry
  %arraydecay = getelementptr inbounds [2 x %struct.P], ptr %a, i64 0, i64 0, !dbg !38
  %upper = getelementptr inbounds %struct.P, ptr %arraydecay, i64 2, !dbg !38
  %6 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 0, !dbg !38
  store ptr %arraydecay, ptr %6, align 8, !dbg !38
  %7 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 1, !dbg !38
  store ptr %upper, ptr %7, align 8, !dbg !38
  %8 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp2, i32 0, i32 2, !dbg !38
  store ptr %arraydecay, ptr %8, align 8, !dbg !38
  br i1 true, label %cont3, label %safec.panic, !dbg !39, !prof !36, !annotation !40

cont3:                                            ; preds = %boundscheck.null
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg-temp4, ptr align 8 %agg-temp2, i64 24, i1 false), !dbg !38
  %wide_ptr.ptr.addr5 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp4, i32 0, i32 0, !dbg !38
  %wide_ptr.ptr6 = load ptr, ptr %wide_ptr.ptr.addr5, align 8, !dbg !38
  %wide_ptr.ub.addr7 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp4, i32 0, i32 1, !dbg !38
  %wide_ptr.ub8 = load ptr, ptr %wide_ptr.ub.addr7, align 8, !dbg !38
  %wide_ptr.lb.addr9 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp4, i32 0, i32 2, !dbg !38
  %wide_ptr.lb10 = load ptr, ptr %wide_ptr.lb.addr9, align 8, !dbg !38
  %call = call i32 @get(i32 noundef 2, ptr noundef %wide_ptr.ptr6, i32 noundef 1), !dbg !39
  %call11 = call i32 (ptr, ...) @printf(ptr noundef %wide_ptr.ptr, i32 noundef %call), !dbg !41
  ret i32 0, !dbg !42

safec.panic:                                      ; preds = %boundscheck.null, %cont, %boundscheck.notnull
  %safec.check = phi ptr [ @safec.check, %boundscheck.notnull ], [ @safec.check.4, %cont ], [ @safec.check.6, %boundscheck.null ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !43
  unreachable
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1

declare i32 @printf(ptr noundef, ...) #2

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
  call void @llvm.trap() #6
  unreachable
}

declare i32 @fflush(ptr)

declare i32 @dprintf(i32, ptr, ...)

; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
declare void @llvm.trap() #4

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define internal i32 @get(i32 noundef %n, ptr noundef %p, i32 noundef %k) #0 !dbg !44 {
entry:
  %n.addr = alloca i32, align 4
  %p.addr = alloca ptr, align 8
  %k.addr = alloca i32, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %tmp = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  store i32 %n, ptr %n.addr, align 4
    #dbg_declare(ptr %n.addr, !49, !DIExpression(), !50)
  store ptr %p, ptr %p.addr, align 8
    #dbg_declare(ptr %p.addr, !51, !DIExpression(), !52)
  store i32 %k, ptr %k.addr, align 4
    #dbg_declare(ptr %k.addr, !53, !DIExpression(), !54)
  %0 = load i32, ptr %k.addr, align 4, !dbg !55
  %1 = load ptr, ptr %p.addr, align 8, !dbg !56
  %2 = load i32, ptr %n.addr, align 4, !dbg !57
  %idx.ext = sext i32 %2 to i64, !dbg !56
  %add.ptr = getelementptr inbounds %struct.P, ptr %1, i64 %idx.ext, !dbg !56
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 0, !dbg !56
  store ptr %1, ptr %3, align 8, !dbg !56
  %4 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 1, !dbg !56
  store ptr %add.ptr, ptr %4, align 8, !dbg !56
  %5 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 2, !dbg !56
  store ptr %1, ptr %5, align 8, !dbg !56
  %6 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 0, !dbg !58
  %7 = load ptr, ptr %6, align 8, !dbg !58
  %idxprom = sext i32 %0 to i64, !dbg !58
  %bound.ptr.arith = getelementptr %struct.P, ptr %7, i64 %idxprom, !dbg !58
  %8 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 0, !dbg !58
  store ptr %bound.ptr.arith, ptr %8, align 8, !dbg !58
  %9 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 1, !dbg !58
  %10 = load ptr, ptr %9, align 8, !dbg !58
  %11 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 1, !dbg !58
  store ptr %10, ptr %11, align 8, !dbg !58
  %12 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 2, !dbg !58
  %13 = load ptr, ptr %12, align 8, !dbg !58
  %14 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 2, !dbg !58
  store ptr %13, ptr %14, align 8, !dbg !58
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 0, !dbg !59
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !59
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 1, !dbg !59
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !59
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 2, !dbg !59
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !59
  %15 = getelementptr %struct.P, ptr %wide_ptr.ptr, i64 1, !dbg !59
  %16 = icmp ule ptr %15, %wide_ptr.ub, !dbg !59, !annotation !35
  br i1 %16, label %cont, label %safec.panic, !dbg !59, !prof !36, !annotation !35

cont:                                             ; preds = %entry
  %17 = icmp ule ptr %wide_ptr.lb, %wide_ptr.ptr, !dbg !59, !annotation !37
  br i1 %17, label %cont1, label %safec.panic, !dbg !59, !prof !36, !annotation !37

cont1:                                            ; preds = %cont
  %18 = icmp ne ptr %wide_ptr.ptr, null, !dbg !59, !nosanitize !23
  br i1 %18, label %cont2, label %safec.panic, !dbg !59, !prof !36, !nosanitize !23

cont2:                                            ; preds = %cont1
  %y = getelementptr inbounds nuw %struct.P, ptr %wide_ptr.ptr, i32 0, i32 1, !dbg !59
  %19 = icmp ne ptr %y, null, !dbg !59, !nosanitize !23
  br i1 %19, label %cont3, label %safec.panic, !dbg !59, !prof !36, !nosanitize !23

cont3:                                            ; preds = %cont2
  %20 = load i32, ptr %y, align 4, !dbg !59
  ret i32 %20, !dbg !60

safec.panic:                                      ; preds = %cont2, %cont1, %cont, %entry
  %safec.check = phi ptr [ @safec.check.8, %entry ], [ @safec.check.10, %cont ], [ @safec.check.12, %cont1 ], [ @safec.check.13, %cont2 ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !61
  unreachable
}

attributes #0 = { noinline nounwind optnone ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #3 = { cold noinline noreturn nounwind }
attributes #4 = { cold noreturn nounwind memory(inaccessiblemem: write) }
attributes #5 = { noreturn nounwind }
attributes #6 = { noreturn }

!llvm.module.flags = !{!8, !9, !10, !11, !12, !13, !14, !15}
!llvm.dbg.cu = !{!16}
!llvm.ident = !{!18}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 4, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "arrow_pk.c", directory: "", checksumkind: CSK_MD5, checksum: "197b9e42f0dcdffb1115a4d9360a7820")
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
!25 = !DICompositeType(tag: DW_TAG_array_type, baseType: !26, size: 128, elements: !30)
!26 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "P", file: !2, line: 2, size: 64, elements: !27)
!27 = !{!28, !29}
!28 = !DIDerivedType(tag: DW_TAG_member, name: "x", scope: !26, file: !2, line: 2, baseType: !22, size: 32)
!29 = !DIDerivedType(tag: DW_TAG_member, name: "y", scope: !26, file: !2, line: 2, baseType: !22, size: 32, offset: 32)
!30 = !{!31}
!31 = !DISubrange(count: 2)
!32 = !DILocation(line: 4, column: 27, scope: !19)
!33 = !DILocation(line: 4, column: 56, scope: !19)
!34 = !{!"bounds-safety-check-ptr-neq-null"}
!35 = !{!"bounds-safety-check-ptr-lt-upper-bound"}
!36 = !{!"branch_weights", i32 1048575, i32 1}
!37 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!38 = !DILocation(line: 4, column: 71, scope: !19)
!39 = !DILocation(line: 4, column: 64, scope: !19)
!40 = !{!"bounds-safety-generic"}
!41 = !DILocation(line: 4, column: 49, scope: !19)
!42 = !DILocation(line: 4, column: 79, scope: !19)
!43 = !DILocation(line: 0, scope: !19)
!44 = distinct !DISubprogram(name: "get", scope: !2, file: !2, line: 3, type: !45, scopeLine: 3, flags: DIFlagPrototyped, spFlags: DISPFlagLocalToUnit | DISPFlagDefinition, unit: !16, retainedNodes: !23)
!45 = !DISubroutineType(types: !46)
!46 = !{!22, !22, !47, !22}
!47 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::n", scope: !2, file: !2, baseType: !48)
!48 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !26, size: 64)
!49 = !DILocalVariable(name: "n", arg: 1, scope: !44, file: !2, line: 3, type: !22)
!50 = !DILocation(line: 3, column: 20, scope: !44)
!51 = !DILocalVariable(name: "p", arg: 2, scope: !44, file: !2, line: 3, type: !47)
!52 = !DILocation(line: 3, column: 49, scope: !44)
!53 = !DILocalVariable(name: "k", arg: 3, scope: !44, file: !2, line: 3, type: !22)
!54 = !DILocation(line: 3, column: 56, scope: !44)
!55 = !DILocation(line: 3, column: 73, scope: !44)
!56 = !DILocation(line: 3, column: 69, scope: !44)
!57 = !DILocation(line: 3, column: 46, scope: !44)
!58 = !DILocation(line: 3, column: 71, scope: !44)
!59 = !DILocation(line: 3, column: 77, scope: !44)
!60 = !DILocation(line: 3, column: 61, scope: !44)
!61 = !DILocation(line: 0, scope: !44)
