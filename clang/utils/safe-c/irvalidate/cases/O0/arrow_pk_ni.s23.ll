; ModuleID = 'arrow_pk_ni.c'
source_filename = "arrow_pk_ni.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%struct.P = type { i32, i32 }
%"__bounds_safety::wide_ptr.bidi_indexable" = type { ptr, ptr, ptr }
%"__bounds_safety::wide_ptr.bidi_indexable.0" = type { ptr, ptr, ptr }

@.src = private unnamed_addr constant [14 x i8] c"arrow_pk_ni.c\00", align 1
@0 = private unnamed_addr constant { i16, i16, [11 x i8] } { i16 -1, i16 0, [11 x i8] c"'struct P'\00" }
@.str = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.src, ptr @.str, i32 3, i32 96 }
@1 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@2 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@3 = private unnamed_addr constant { i16, i16, [6 x i8] } { i16 0, i16 11, [6 x i8] c"'int'\00" }
@safec.check.1 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.src, ptr @.str, i32 3, i32 96 }
@__const.main.a = private unnamed_addr constant [2 x %struct.P] [%struct.P { i32 1, i32 2 }, %struct.P { i32 3, i32 4 }], align 4
@.str.2 = private unnamed_addr constant [4 x i8] c"%d\0A\00", align 1, !dbg !0
@.str.3 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer above bounds while casting\00", align 1
@safec.check.4 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.src, ptr @.str.3, i32 4, i32 85 }
@.str.5 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer below bounds while casting\00", align 1
@safec.check.6 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.src, ptr @.str.5, i32 4, i32 85 }
@.str.7 = private unnamed_addr constant [20 x i8] c"Bounds check failed\00", align 1
@safec.check.8 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.src, ptr @.str.7, i32 4, i32 93 }
@__safec_type_differs_or_defined_without_safe_c.get.AAC38A3BC7EF50E3 = weak_odr constant i8 0
@__safec_type_differs_or_defined_without_safe_c.get.struct.P.DAA7AD3976670B38 = weak_odr constant i8 0
@__safec_type_differs_or_defined_without_safe_c.main.F9B2E0A5F5F1F6F7 = weak_odr constant i8 0

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @get(i32 noundef %n, ptr noundef %p, i32 noundef %k) #0 !dbg !19 {
entry:
  %n.addr = alloca i32, align 4
  %p.addr = alloca ptr, align 8
  %k.addr = alloca i32, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  store i32 %n, ptr %n.addr, align 4
    #dbg_declare(ptr %n.addr, !30, !DIExpression(), !31)
  store ptr %p, ptr %p.addr, align 8
    #dbg_declare(ptr %p.addr, !32, !DIExpression(), !33)
  store i32 %k, ptr %k.addr, align 4
    #dbg_declare(ptr %k.addr, !34, !DIExpression(), !35)
  %0 = load ptr, ptr %p.addr, align 8, !dbg !36
  %1 = load i32, ptr %n.addr, align 4, !dbg !37
  %idx.ext = sext i32 %1 to i64, !dbg !36
  %add.ptr = getelementptr inbounds %struct.P, ptr %0, i64 %idx.ext, !dbg !36
  %2 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !36
  store ptr %0, ptr %2, align 8, !dbg !36
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !36
  store ptr %add.ptr, ptr %3, align 8, !dbg !36
  %4 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !36
  store ptr %0, ptr %4, align 8, !dbg !36
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !38
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !38
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !38
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !38
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !38
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !38
  %5 = load i32, ptr %k.addr, align 4, !dbg !39
  %idx.ext1 = sext i32 %5 to i64, !dbg !38
  %add.ptr2 = getelementptr inbounds %struct.P, ptr %wide_ptr.ptr, i64 %idx.ext1, !dbg !38
  %6 = icmp ne ptr %add.ptr2, null, !dbg !38, !nosanitize !29
  br i1 %6, label %cont, label %safec.panic, !dbg !38, !prof !40, !nosanitize !29

cont:                                             ; preds = %entry
  %y = getelementptr inbounds nuw %struct.P, ptr %add.ptr2, i32 0, i32 1, !dbg !38
  %7 = icmp ne ptr %y, null, !dbg !38, !nosanitize !29
  br i1 %7, label %cont3, label %safec.panic, !dbg !38, !prof !40, !nosanitize !29

cont3:                                            ; preds = %cont
  %8 = load i32, ptr %y, align 4, !dbg !38
  ret i32 %8, !dbg !41

safec.panic:                                      ; preds = %cont, %entry
  %safec.check = phi ptr [ @safec.check, %entry ], [ @safec.check.1, %cont ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !42
  unreachable
}

; Function Attrs: cold noinline noreturn nounwind
define linkonce_odr hidden void @__safec_panic_at(ptr %0) #1 {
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
  %12 = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @1, ptr %3, i32 %7, i32 %9, ptr %5)
  br label %stop

in:                                               ; preds = %1
  %13 = call i32 (i32, ptr, ...) @dprintf(i32 2, ptr @2, ptr %3, ptr %5)
  br label %stop

stop:                                             ; preds = %in, %at
  call void @llvm.trap() #6
  unreachable
}

declare i32 @fflush(ptr)

declare i32 @dprintf(i32, ptr, ...)

; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
declare void @llvm.trap() #2

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @main(i32 noundef %argc, ptr noundef %argv) #0 !dbg !43 {
entry:
  %retval = alloca i32, align 4
  %argc.addr = alloca i32, align 4
  %argv.addr = alloca ptr, align 8
  %a = alloca [2 x %struct.P], align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %agg-temp2 = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  %agg-temp4 = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  store i32 0, ptr %retval, align 4
  store i32 %argc, ptr %argc.addr, align 4
    #dbg_declare(ptr %argc.addr, !49, !DIExpression(), !50)
  store ptr %argv, ptr %argv.addr, align 8
    #dbg_declare(ptr %argv.addr, !51, !DIExpression(), !52)
  %0 = load ptr, ptr %argv.addr, align 8, !dbg !53
  %1 = load i32, ptr %argc.addr, align 4, !dbg !52
  %idx.ext = sext i32 %1 to i64, !dbg !53
  %add.ptr = getelementptr inbounds ptr, ptr %0, i64 %idx.ext, !dbg !53
    #dbg_declare(ptr %a, !54, !DIExpression(), !58)
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a, ptr align 4 @__const.main.a, i64 16, i1 false), !dbg !58
  %2 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 0, !dbg !59
  store ptr @.str.2, ptr %2, align 8, !dbg !59
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 1, !dbg !59
  store ptr getelementptr inbounds nuw (i8, ptr @.str.2, i64 4), ptr %3, align 8, !dbg !59
  %4 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 2, !dbg !59
  store ptr @.str.2, ptr %4, align 8, !dbg !59
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 0, !dbg !59
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !59
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 1, !dbg !59
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !59
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 2, !dbg !59
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !59
  %5 = icmp ne ptr %wide_ptr.ptr, null, !dbg !59, !annotation !60
  br i1 %5, label %boundscheck.notnull, label %boundscheck.null, !dbg !59, !annotation !60

boundscheck.notnull:                              ; preds = %entry
  %6 = icmp ult ptr %wide_ptr.ptr, %wide_ptr.ub, !dbg !59, !annotation !61
  br i1 %6, label %cont, label %safec.panic, !dbg !59, !prof !40, !annotation !61

cont:                                             ; preds = %boundscheck.notnull
  %7 = icmp uge ptr %wide_ptr.ptr, %wide_ptr.lb, !dbg !59, !annotation !62
  br i1 %7, label %cont1, label %safec.panic, !dbg !59, !prof !40, !annotation !62

cont1:                                            ; preds = %cont
  br label %boundscheck.null, !dbg !59

boundscheck.null:                                 ; preds = %cont1, %entry
  %arraydecay = getelementptr inbounds [2 x %struct.P], ptr %a, i64 0, i64 0, !dbg !63
  %upper = getelementptr inbounds %struct.P, ptr %arraydecay, i64 2, !dbg !63
  %8 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp2, i32 0, i32 0, !dbg !63
  store ptr %arraydecay, ptr %8, align 8, !dbg !63
  %9 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp2, i32 0, i32 1, !dbg !63
  store ptr %upper, ptr %9, align 8, !dbg !63
  %10 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp2, i32 0, i32 2, !dbg !63
  store ptr %arraydecay, ptr %10, align 8, !dbg !63
  %11 = load i32, ptr %argc.addr, align 4, !dbg !64
  br i1 true, label %cont3, label %safec.panic, !dbg !65, !prof !40, !annotation !66

cont3:                                            ; preds = %boundscheck.null
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg-temp4, ptr align 8 %agg-temp2, i64 24, i1 false), !dbg !63
  %wide_ptr.ptr.addr5 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp4, i32 0, i32 0, !dbg !63
  %wide_ptr.ptr6 = load ptr, ptr %wide_ptr.ptr.addr5, align 8, !dbg !63
  %wide_ptr.ub.addr7 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp4, i32 0, i32 1, !dbg !63
  %wide_ptr.ub8 = load ptr, ptr %wide_ptr.ub.addr7, align 8, !dbg !63
  %wide_ptr.lb.addr9 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp4, i32 0, i32 2, !dbg !63
  %wide_ptr.lb10 = load ptr, ptr %wide_ptr.lb.addr9, align 8, !dbg !63
  %call = call i32 @get(i32 noundef 2, ptr noundef %wide_ptr.ptr6, i32 noundef %11), !dbg !65
  %call11 = call i32 (ptr, ...) @printf(ptr noundef %wide_ptr.ptr, i32 noundef %call), !dbg !67
  ret i32 0, !dbg !68

safec.panic:                                      ; preds = %boundscheck.null, %cont, %boundscheck.notnull
  %safec.check = phi ptr [ @safec.check.4, %boundscheck.notnull ], [ @safec.check.6, %cont ], [ @safec.check.8, %boundscheck.null ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !69
  unreachable
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3

declare i32 @printf(ptr noundef, ...) #4

attributes #0 = { noinline nounwind optnone ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { cold noinline noreturn nounwind }
attributes #2 = { cold noreturn nounwind memory(inaccessiblemem: write) }
attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #4 = { "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #5 = { noreturn nounwind }
attributes #6 = { noreturn }

!llvm.module.flags = !{!8, !9, !10, !11, !12, !13, !14, !15}
!llvm.dbg.cu = !{!16}
!llvm.ident = !{!18}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 4, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "arrow_pk_ni.c", directory: "/private/tmp/claude-501/-Users-csmith-git/aa11a307-c107-40be-b345-6f6a255c77fe/scratchpad/validator/cases", checksumkind: CSK_MD5, checksum: "46fdb46dba03b834fc1313a7eee0dc58")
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
!16 = distinct !DICompileUnit(language: DW_LANG_C11, file: !2, producer: "clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 6b917858fbd64956ecf2a69758d93dc4d072ca0f)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, globals: !17, splitDebugInlining: false, nameTableKind: Apple, sysroot: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk", sdk: "MacOSX.sdk")
!17 = !{!0}
!18 = !{!"clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 6b917858fbd64956ecf2a69758d93dc4d072ca0f)"}
!19 = distinct !DISubprogram(name: "get", scope: !2, file: !2, line: 3, type: !20, scopeLine: 3, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !16, retainedNodes: !29)
!20 = !DISubroutineType(types: !21)
!21 = !{!22, !22, !23, !22}
!22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!23 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::n", scope: !2, file: !2, baseType: !24)
!24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !25, size: 64)
!25 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "P", file: !2, line: 2, size: 64, elements: !26)
!26 = !{!27, !28}
!27 = !DIDerivedType(tag: DW_TAG_member, name: "x", scope: !25, file: !2, line: 2, baseType: !22, size: 32)
!28 = !DIDerivedType(tag: DW_TAG_member, name: "y", scope: !25, file: !2, line: 2, baseType: !22, size: 32, offset: 32)
!29 = !{}
!30 = !DILocalVariable(name: "n", arg: 1, scope: !19, file: !2, line: 3, type: !22)
!31 = !DILocation(line: 3, column: 39, scope: !19)
!32 = !DILocalVariable(name: "p", arg: 2, scope: !19, file: !2, line: 3, type: !23)
!33 = !DILocation(line: 3, column: 68, scope: !19)
!34 = !DILocalVariable(name: "k", arg: 3, scope: !19, file: !2, line: 3, type: !22)
!35 = !DILocation(line: 3, column: 75, scope: !19)
!36 = !DILocation(line: 3, column: 88, scope: !19)
!37 = !DILocation(line: 3, column: 65, scope: !19)
!38 = !DILocation(line: 3, column: 96, scope: !19)
!39 = !DILocation(line: 3, column: 92, scope: !19)
!40 = !{!"branch_weights", i32 1048575, i32 1}
!41 = !DILocation(line: 3, column: 80, scope: !19)
!42 = !DILocation(line: 0, scope: !19)
!43 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 4, type: !44, scopeLine: 4, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !16, retainedNodes: !29)
!44 = !DISubroutineType(types: !45)
!45 = !{!22, !22, !46}
!46 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::argc", scope: !2, file: !2, baseType: !47)
!47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !48, size: 64)
!48 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !4, size: 64)
!49 = !DILocalVariable(name: "argc", arg: 1, scope: !43, file: !2, line: 4, type: !22)
!50 = !DILocation(line: 4, column: 14, scope: !43)
!51 = !DILocalVariable(name: "argv", arg: 2, scope: !43, file: !2, line: 4, type: !46)
!52 = !DILocation(line: 4, column: 27, scope: !43)
!53 = !DILocation(line: 4, column: 41, scope: !43)
!54 = !DILocalVariable(name: "a", scope: !43, file: !2, line: 4, type: !55)
!55 = !DICompositeType(tag: DW_TAG_array_type, baseType: !25, size: 128, elements: !56)
!56 = !{!57}
!57 = !DISubrange(count: 2)
!58 = !DILocation(line: 4, column: 56, scope: !43)
!59 = !DILocation(line: 4, column: 85, scope: !43)
!60 = !{!"bounds-safety-check-ptr-neq-null"}
!61 = !{!"bounds-safety-check-ptr-lt-upper-bound"}
!62 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!63 = !DILocation(line: 4, column: 100, scope: !43)
!64 = !DILocation(line: 4, column: 103, scope: !43)
!65 = !DILocation(line: 4, column: 93, scope: !43)
!66 = !{!"bounds-safety-generic"}
!67 = !DILocation(line: 4, column: 78, scope: !43)
!68 = !DILocation(line: 4, column: 111, scope: !43)
!69 = !DILocation(line: 0, scope: !43)
