; ModuleID = 'stack_var.c'
source_filename = "stack_var.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%"__bounds_safety::wide_ptr.bidi_indexable" = type { ptr, ptr, ptr }

@__const.main.a = private unnamed_addr constant [4 x i32] [i32 1, i32 2, i32 3, i32 4], align 4
@.str = private unnamed_addr constant [12 x i8] c"stack_var.c\00", align 1
@.str.1 = private unnamed_addr constant [58 x i8] c"Bounds check failed: indexing above upper bound in 'a[i]'\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 2, i32 88 }
@0 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@1 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@.str.2 = private unnamed_addr constant [64 x i8] c"Bounds check failed: indexing overflows address space in 'a[i]'\00", align 1
@safec.check.3 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.2, i32 2, i32 88 }
@.str.4 = private unnamed_addr constant [58 x i8] c"Bounds check failed: indexing below lower bound in 'a[i]'\00", align 1
@safec.check.5 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.4, i32 2, i32 88 }
@2 = private unnamed_addr constant { i16, i16, [6 x i8] } { i16 0, i16 11, [6 x i8] c"'int'\00" }
@.str.6 = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check.7 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.6, i32 2, i32 88 }
@.str.8 = private unnamed_addr constant [4 x i8] c"%d\0A\00", align 1, !dbg !0
@.str.9 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer above bounds while casting\00", align 1
@safec.check.10 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.9, i32 2, i32 100 }
@.str.11 = private unnamed_addr constant [56 x i8] c"Bounds check failed: Pointer below bounds while casting\00", align 1
@safec.check.12 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.11, i32 2, i32 100 }
@safec.check.13 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 2, i32 108 }
@safec.check.14 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.2, i32 2, i32 108 }
@safec.check.15 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.4, i32 2, i32 108 }
@safec.check.16 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.6, i32 2, i32 108 }
@__safec_type_differs_or_defined_without_safe_c.main.F9B2E0A5F5F1F6F7 = weak_odr constant i8 0

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @main(i32 noundef %argc, ptr noundef %argv) #0 !dbg !19 {
entry:
  %retval = alloca i32, align 4
  %argc.addr = alloca i32, align 4
  %argv.addr = alloca ptr, align 8
  %a = alloca [4 x i32], align 4
  %i = alloca i32, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  store i32 0, ptr %retval, align 4
  store i32 %argc, ptr %argc.addr, align 4
    #dbg_declare(ptr %argc.addr, !27, !DIExpression(), !28)
  store ptr %argv, ptr %argv.addr, align 8
    #dbg_declare(ptr %argv.addr, !29, !DIExpression(), !30)
  %0 = load ptr, ptr %argv.addr, align 8, !dbg !31
  %1 = load i32, ptr %argc.addr, align 4, !dbg !30
  %idx.ext = sext i32 %1 to i64, !dbg !31
  %add.ptr = getelementptr inbounds ptr, ptr %0, i64 %idx.ext, !dbg !31
    #dbg_declare(ptr %a, !32, !DIExpression(), !34)
  call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a, ptr align 4 @__const.main.a, i64 16, i1 false), !dbg !34
    #dbg_declare(ptr %i, !35, !DIExpression(), !36)
  %2 = load i32, ptr %argc.addr, align 4, !dbg !37
  store i32 %2, ptr %i, align 4, !dbg !36
  %arraydecay = getelementptr inbounds [4 x i32], ptr %a, i64 0, i64 0, !dbg !38
  %upper = getelementptr inbounds i32, ptr %arraydecay, i64 5, !dbg !38
  %3 = load i32, ptr %i, align 4, !dbg !39
  %idxprom = sext i32 %3 to i64, !dbg !38
  %arrayidx = getelementptr i32, ptr %arraydecay, i64 %idxprom, !dbg !38
  %4 = getelementptr i32, ptr %arrayidx, i64 1, !dbg !38, !annotation !40
  %5 = icmp ule ptr %4, %upper, !dbg !38, !annotation !40
  br i1 %5, label %cont, label %safec.panic, !dbg !38, !prof !41, !annotation !40

cont:                                             ; preds = %entry
  %6 = icmp ule ptr %arrayidx, %4, !dbg !38, !annotation !40
  br i1 %6, label %cont1, label %safec.panic, !dbg !38, !prof !41, !annotation !40

cont1:                                            ; preds = %cont
  %7 = icmp uge ptr %arrayidx, %arraydecay, !dbg !38, !annotation !42
  br i1 %7, label %cont2, label %safec.panic, !dbg !38, !prof !41, !annotation !42

cont2:                                            ; preds = %cont1
  %8 = icmp ne ptr %arrayidx, null, !dbg !38, !nosanitize !26
  br i1 %8, label %cont3, label %safec.panic, !dbg !38, !prof !41, !nosanitize !26

cont3:                                            ; preds = %cont2
  store i32 3, ptr %arrayidx, align 4, !dbg !38
  %9 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !43
  store ptr @.str.8, ptr %9, align 8, !dbg !43
  %10 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !43
  store ptr getelementptr inbounds nuw (i8, ptr @.str.8, i64 4), ptr %10, align 8, !dbg !43
  %11 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !43
  store ptr @.str.8, ptr %11, align 8, !dbg !43
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 0, !dbg !43
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !43
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 1, !dbg !43
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !43
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp, i32 0, i32 2, !dbg !43
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !43
  %12 = icmp ne ptr %wide_ptr.ptr, null, !dbg !43, !annotation !44
  br i1 %12, label %boundscheck.notnull, label %boundscheck.null, !dbg !43, !annotation !44

boundscheck.notnull:                              ; preds = %cont3
  %13 = icmp ult ptr %wide_ptr.ptr, %wide_ptr.ub, !dbg !43, !annotation !45
  br i1 %13, label %cont4, label %safec.panic, !dbg !43, !prof !41, !annotation !45

cont4:                                            ; preds = %boundscheck.notnull
  %14 = icmp uge ptr %wide_ptr.ptr, %wide_ptr.lb, !dbg !43, !annotation !42
  br i1 %14, label %cont5, label %safec.panic, !dbg !43, !prof !41, !annotation !42

cont5:                                            ; preds = %cont4
  br label %boundscheck.null, !dbg !43

boundscheck.null:                                 ; preds = %cont5, %cont3
  %arraydecay6 = getelementptr inbounds [4 x i32], ptr %a, i64 0, i64 0, !dbg !46
  %upper7 = getelementptr inbounds i32, ptr %arraydecay6, i64 4, !dbg !46
  %15 = load i32, ptr %i, align 4, !dbg !47
  %idxprom8 = sext i32 %15 to i64, !dbg !46
  %arrayidx9 = getelementptr i32, ptr %arraydecay6, i64 %idxprom8, !dbg !46
  %16 = getelementptr i32, ptr %arrayidx9, i64 1, !dbg !46, !annotation !40
  %17 = icmp ule ptr %16, %upper7, !dbg !46, !annotation !40
  br i1 %17, label %cont10, label %safec.panic, !dbg !46, !prof !41, !annotation !40

cont10:                                           ; preds = %boundscheck.null
  %18 = icmp ule ptr %arrayidx9, %16, !dbg !46, !annotation !40
  br i1 %18, label %cont11, label %safec.panic, !dbg !46, !prof !41, !annotation !40

cont11:                                           ; preds = %cont10
  %19 = icmp uge ptr %arrayidx9, %arraydecay6, !dbg !46, !annotation !42
  br i1 %19, label %cont12, label %safec.panic, !dbg !46, !prof !41, !annotation !42

cont12:                                           ; preds = %cont11
  %20 = icmp ne ptr %arrayidx9, null, !dbg !46, !nosanitize !26
  br i1 %20, label %cont13, label %safec.panic, !dbg !46, !prof !41, !nosanitize !26

cont13:                                           ; preds = %cont12
  %21 = load i32, ptr %arrayidx9, align 4, !dbg !46
  %call = call i32 (ptr, ...) @printf(ptr noundef %wide_ptr.ptr, i32 noundef %21), !dbg !48
  ret i32 0, !dbg !49

safec.panic:                                      ; preds = %cont12, %cont11, %cont10, %boundscheck.null, %cont4, %boundscheck.notnull, %cont2, %cont1, %cont, %entry
  %safec.check = phi ptr [ @safec.check, %entry ], [ @safec.check.3, %cont ], [ @safec.check.5, %cont1 ], [ @safec.check.7, %cont2 ], [ @safec.check.10, %boundscheck.notnull ], [ @safec.check.12, %cont4 ], [ @safec.check.13, %boundscheck.null ], [ @safec.check.14, %cont10 ], [ @safec.check.15, %cont11 ], [ @safec.check.16, %cont12 ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !50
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

declare i32 @printf(ptr noundef, ...) #4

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
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 2, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "stack_var.c", directory: "", checksumkind: CSK_MD5, checksum: "59637f8c8de55337f80937d0445391cf")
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
!19 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 2, type: !20, scopeLine: 2, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !16, retainedNodes: !26)
!20 = !DISubroutineType(types: !21)
!21 = !{!22, !22, !23}
!22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!23 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::argc", scope: !2, file: !2, baseType: !24)
!24 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !25, size: 64)
!25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !4, size: 64)
!26 = !{}
!27 = !DILocalVariable(name: "argc", arg: 1, scope: !19, file: !2, line: 2, type: !22)
!28 = !DILocation(line: 2, column: 14, scope: !19)
!29 = !DILocalVariable(name: "argv", arg: 2, scope: !19, file: !2, line: 2, type: !23)
!30 = !DILocation(line: 2, column: 27, scope: !19)
!31 = !DILocation(line: 2, column: 41, scope: !19)
!32 = !DILocalVariable(name: "a", scope: !19, file: !2, line: 2, type: !33)
!33 = !DICompositeType(tag: DW_TAG_array_type, baseType: !22, size: 128, elements: !6)
!34 = !DILocation(line: 2, column: 51, scope: !19)
!35 = !DILocalVariable(name: "i", scope: !19, file: !2, line: 2, type: !22)
!36 = !DILocation(line: 2, column: 73, scope: !19)
!37 = !DILocation(line: 2, column: 77, scope: !19)
!38 = !DILocation(line: 2, column: 88, scope: !19)
!39 = !DILocation(line: 2, column: 85, scope: !19)
!40 = !{!"bounds-safety-check-ptr-le-upper-bound"}
!41 = !{!"branch_weights", i32 1048575, i32 1}
!42 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!43 = !DILocation(line: 2, column: 100, scope: !19)
!44 = !{!"bounds-safety-check-ptr-neq-null"}
!45 = !{!"bounds-safety-check-ptr-lt-upper-bound"}
!46 = !DILocation(line: 2, column: 108, scope: !19)
!47 = !DILocation(line: 2, column: 110, scope: !19)
!48 = !DILocation(line: 2, column: 93, scope: !19)
!49 = !DILocation(line: 2, column: 115, scope: !19)
!50 = !DILocation(line: 0, scope: !19)
