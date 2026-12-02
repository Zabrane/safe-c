; ModuleID = '/src/safe-c/tests/safe-c-attack-spatial/p/gen/g0126.c'
source_filename = "/src/safe-c/tests/safe-c-attack-spatial/p/gen/g0126.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%struct.W = type { i32, [5 x i8], [4 x i8] }
%"__bounds_safety::wide_ptr.bidi_indexable" = type { ptr, ptr, ptr }
%"__bounds_safety::wide_ptr.bidi_indexable.0" = type { ptr, ptr, ptr }

@.str = private unnamed_addr constant [54 x i8] c"/src/safe-c/tests/safe-c-attack-spatial/p/gen/g0126.c\00", align 1
@.str.1 = private unnamed_addr constant [48 x i8] c"Bounds check failed: Dereferencing above bounds\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 12, i32 8 }
@0 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@1 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@.str.2 = private unnamed_addr constant [48 x i8] c"Bounds check failed: Dereferencing below bounds\00", align 1
@safec.check.3 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.2, i32 12, i32 8 }
@2 = private unnamed_addr constant { i16, i16, [11 x i8] } { i16 -1, i16 0, [11 x i8] c"'struct W'\00" }
@.str.4 = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check.5 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.4, i32 12, i32 8 }
@safec.check.6 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.1, i32 12, i32 1 }
@safec.check.7 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.2, i32 12, i32 1 }
@3 = private unnamed_addr constant { i16, i16, [7 x i8] } { i16 0, i16 7, [7 x i8] c"'char'\00" }
@safec.check.8 = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.str, ptr @.str.4, i32 12, i32 15 }
@__safec_type_differs_or_defined_without_safe_c.main.889BABC64C60F8BF = weak_odr constant i8 0

; Function Attrs: noinline nounwind optnone ssp uwtable(sync)
define i32 @main() #0 !dbg !20 {
entry:
  %retval = alloca i32, align 4
  %w = alloca %struct.W, align 4
  %pw = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  %vi = alloca i64, align 8
  %i = alloca i32, align 4
  %agg-temp = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %tmp = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %tmp1 = alloca %"__bounds_safety::wide_ptr.bidi_indexable.0", align 8
  %agg-temp2 = alloca %"__bounds_safety::wide_ptr.bidi_indexable", align 8
  store i32 0, ptr %retval, align 4
    #dbg_declare(ptr %w, !25, !DIExpression(), !38)
  call void @llvm.memset.p0.i64(ptr align 4 %w, i8 0, i64 16, i1 false), !dbg !38
    #dbg_declare(ptr %pw, !39, !DIExpression(), !46)
  %0 = getelementptr %struct.W, ptr %w, i64 1, !dbg !47
  %1 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %pw, i32 0, i32 0, !dbg !47
  store ptr %w, ptr %1, align 8, !dbg !47
  %2 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %pw, i32 0, i32 1, !dbg !47
  store ptr %0, ptr %2, align 8, !dbg !47
  %3 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %pw, i32 0, i32 2, !dbg !47
  store ptr %w, ptr %3, align 8, !dbg !47
    #dbg_declare(ptr %vi, !48, !DIExpression(), !50)
  store volatile i64 -128, ptr %vi, align 8, !dbg !50
    #dbg_declare(ptr %i, !51, !DIExpression(), !52)
  %4 = load volatile i64, ptr %vi, align 8, !dbg !53
  %conv = trunc i64 %4 to i32, !dbg !54
  store i32 %conv, ptr %i, align 4, !dbg !52
  %5 = load i32, ptr %i, align 4, !dbg !55
  call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg-temp2, ptr align 8 %pw, i64 24, i1 false), !dbg !56
  %wide_ptr.ptr.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp2, i32 0, i32 0, !dbg !57
  %wide_ptr.ptr = load ptr, ptr %wide_ptr.ptr.addr, align 8, !dbg !57
  %wide_ptr.ub.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp2, i32 0, i32 1, !dbg !57
  %wide_ptr.ub = load ptr, ptr %wide_ptr.ub.addr, align 8, !dbg !57
  %wide_ptr.lb.addr = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable", ptr %agg-temp2, i32 0, i32 2, !dbg !57
  %wide_ptr.lb = load ptr, ptr %wide_ptr.lb.addr, align 8, !dbg !57
  %6 = getelementptr %struct.W, ptr %wide_ptr.ptr, i64 1, !dbg !57
  %7 = icmp ule ptr %6, %wide_ptr.ub, !dbg !57, !annotation !58
  br label %cont, !dbg !57, !prof !59, !annotation !58

cont:                                             ; preds = %entry
  %8 = icmp ule ptr %wide_ptr.lb, %wide_ptr.ptr, !dbg !57, !annotation !60
  br i1 %8, label %cont3, label %safec.panic, !dbg !57, !prof !59, !annotation !60

cont3:                                            ; preds = %cont
  %9 = icmp ne ptr %wide_ptr.ptr, null, !dbg !57, !nosanitize !24
  br i1 %9, label %cont4, label %safec.panic, !dbg !57, !prof !59, !nosanitize !24

cont4:                                            ; preds = %cont3
  %f = getelementptr inbounds nuw %struct.W, ptr %wide_ptr.ptr, i32 0, i32 1, !dbg !57
  %arraydecay = getelementptr inbounds [5 x i8], ptr %f, i64 0, i64 0, !dbg !56
  %upper = getelementptr inbounds i8, ptr %arraydecay, i64 5, !dbg !56
  %10 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp1, i32 0, i32 0, !dbg !56
  store ptr %arraydecay, ptr %10, align 8, !dbg !56
  %11 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp1, i32 0, i32 1, !dbg !56
  store ptr %upper, ptr %11, align 8, !dbg !56
  %12 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp1, i32 0, i32 2, !dbg !56
  store ptr %arraydecay, ptr %12, align 8, !dbg !56
  %13 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp1, i32 0, i32 0, !dbg !61
  %14 = load ptr, ptr %13, align 8, !dbg !61
  %bound.ptr.arith = getelementptr i8, ptr %14, i64 0, !dbg !61
  %15 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 0, !dbg !61
  store ptr %bound.ptr.arith, ptr %15, align 8, !dbg !61
  %16 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp1, i32 0, i32 1, !dbg !61
  %17 = load ptr, ptr %16, align 8, !dbg !61
  %18 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 1, !dbg !61
  store ptr %17, ptr %18, align 8, !dbg !61
  %19 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp1, i32 0, i32 2, !dbg !61
  %20 = load ptr, ptr %19, align 8, !dbg !61
  %21 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 2, !dbg !61
  store ptr %20, ptr %21, align 8, !dbg !61
  %22 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 0, !dbg !62
  %23 = load ptr, ptr %22, align 8, !dbg !62
  %idxprom = zext i32 %5 to i64, !dbg !62
  %bound.ptr.arith5 = getelementptr i8, ptr %23, i64 %idxprom, !dbg !62
  %24 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 0, !dbg !62
  store ptr %bound.ptr.arith5, ptr %24, align 8, !dbg !62
  %25 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 1, !dbg !62
  %26 = load ptr, ptr %25, align 8, !dbg !62
  %27 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 1, !dbg !62
  store ptr %26, ptr %27, align 8, !dbg !62
  %28 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %tmp, i32 0, i32 2, !dbg !62
  %29 = load ptr, ptr %28, align 8, !dbg !62
  %30 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 2, !dbg !62
  store ptr %29, ptr %30, align 8, !dbg !62
  %wide_ptr.ptr.addr6 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 0, !dbg !63
  %wide_ptr.ptr7 = load ptr, ptr %wide_ptr.ptr.addr6, align 8, !dbg !63
  %wide_ptr.ub.addr8 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 1, !dbg !63
  %wide_ptr.ub9 = load ptr, ptr %wide_ptr.ub.addr8, align 8, !dbg !63
  %wide_ptr.lb.addr10 = getelementptr inbounds nuw %"__bounds_safety::wide_ptr.bidi_indexable.0", ptr %agg-temp, i32 0, i32 2, !dbg !63
  %wide_ptr.lb11 = load ptr, ptr %wide_ptr.lb.addr10, align 8, !dbg !63
  %31 = icmp ult ptr %wide_ptr.ptr7, %wide_ptr.ub9, !dbg !63, !annotation !58
  br i1 %31, label %cont12, label %safec.panic, !dbg !63, !prof !59, !annotation !58

cont12:                                           ; preds = %cont4
  %32 = icmp uge ptr %wide_ptr.ptr7, %wide_ptr.lb11, !dbg !63, !annotation !60
  br i1 %32, label %cont13, label %safec.panic, !dbg !63, !prof !59, !annotation !60

cont13:                                           ; preds = %cont12
  %33 = icmp ne ptr %wide_ptr.ptr7, null, !dbg !64, !nosanitize !24
  br i1 %33, label %cont14, label %safec.panic, !dbg !64, !prof !59, !nosanitize !24

cont14:                                           ; preds = %cont13
  store i8 1, ptr %wide_ptr.ptr7, align 1, !dbg !64
  ret i32 0, !dbg !65

safec.panic:                                      ; preds = %cont13, %cont12, %cont4, %cont3, %cont, %entry
  %safec.check = phi ptr [ @safec.check, %entry ], [ @safec.check.3, %cont ], [ @safec.check.5, %cont3 ], [ @safec.check.6, %cont4 ], [ @safec.check.7, %cont12 ], [ @safec.check.8, %cont13 ]
  call void @__safec_panic_at(ptr %safec.check) #5, !dbg !66
  unreachable
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2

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

attributes #0 = { noinline nounwind optnone ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: write) }
attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #3 = { cold noinline noreturn nounwind }
attributes #4 = { cold noreturn nounwind memory(inaccessiblemem: write) }
attributes #5 = { noreturn nounwind }
attributes #6 = { noreturn }

!llvm.module.flags = !{!0, !1, !2, !3, !4, !5, !6, !7}
!llvm.dbg.cu = !{!8}
!llvm.ident = !{!19}

!0 = !{i32 2, !"SDK Version", [2 x i32] [i32 27, i32 0]}
!1 = !{i32 7, !"Dwarf Version", i32 5}
!2 = !{i32 2, !"Debug Info Version", i32 3}
!3 = !{i32 2, !"debugger-tuning", !"lldb"}
!4 = !{i32 4, !"probe-stack", !"inline-asm"}
!5 = !{i32 8, !"PIC Level", i32 2}
!6 = !{i32 7, !"uwtable", i32 1}
!7 = !{i32 7, !"frame-pointer", i32 4}
!8 = distinct !DICompileUnit(language: DW_LANG_C11, file: !9, producer: "clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 654a76c28663910ace47bdc678755a5ad0b94d0f)", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug, enums: !10, retainedTypes: !17, splitDebugInlining: false, nameTableKind: Apple, sysroot: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk", sdk: "MacOSX.sdk")
!9 = !DIFile(filename: "/src/safe-c/tests/safe-c-attack-spatial/p/gen/g0126.c", directory: "", checksumkind: CSK_MD5, checksum: "e5bfb88c348aaaff71256bf164b07011")
!10 = !{!11}
!11 = !DICompositeType(tag: DW_TAG_enumeration_type, name: "K", file: !12, line: 6, baseType: !13, size: 32, elements: !14)
!12 = !DIFile(filename: "/src/safe-c/tests/safe-c-attack-spatial/p/gen/g0126.c", directory: "", checksumkind: CSK_MD5, checksum: "e5bfb88c348aaaff71256bf164b07011")
!13 = !DIBasicType(name: "unsigned int", size: 32, encoding: DW_ATE_unsigned)
!14 = !{!15, !16}
!15 = !DIEnumerator(name: "K0", value: 0)
!16 = !DIEnumerator(name: "K1", value: 1)
!17 = !{!18, !11}
!18 = !DIBasicType(name: "long", size: 64, encoding: DW_ATE_signed)
!19 = !{!"clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 654a76c28663910ace47bdc678755a5ad0b94d0f)"}
!20 = distinct !DISubprogram(name: "main", scope: !12, file: !12, line: 11, type: !21, scopeLine: 11, flags: DIFlagPrototyped, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !24)
!21 = !DISubroutineType(types: !22)
!22 = !{!23}
!23 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!24 = !{}
!25 = !DILocalVariable(name: "w", scope: !20, file: !12, line: 11, type: !26)
!26 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "W", file: !12, line: 10, size: 128, elements: !27)
!27 = !{!28, !29, !34}
!28 = !DIDerivedType(tag: DW_TAG_member, name: "h", scope: !26, file: !12, line: 10, baseType: !23, size: 32)
!29 = !DIDerivedType(tag: DW_TAG_member, name: "f", scope: !26, file: !12, line: 10, baseType: !30, size: 40, offset: 32)
!30 = !DICompositeType(tag: DW_TAG_array_type, baseType: !31, size: 40, elements: !32)
!31 = !DIBasicType(name: "char", size: 8, encoding: DW_ATE_signed_char)
!32 = !{!33}
!33 = !DISubrange(count: 5)
!34 = !DIDerivedType(tag: DW_TAG_member, name: "t", scope: !26, file: !12, line: 10, baseType: !35, size: 32, offset: 72)
!35 = !DICompositeType(tag: DW_TAG_array_type, baseType: !31, size: 32, elements: !36)
!36 = !{!37}
!37 = !DISubrange(count: 4)
!38 = !DILocation(line: 11, column: 25, scope: !20)
!39 = !DILocalVariable(name: "pw", scope: !20, file: !12, line: 11, type: !40)
!40 = !DICompositeType(tag: DW_TAG_structure_type, name: "__bounds_safety::wide_ptr.bidi_indexable", scope: !12, size: 192, align: 64, elements: !41)
!41 = !{!42, !44, !45}
!42 = !DIDerivedType(tag: DW_TAG_member, name: "ptr", scope: !12, file: !12, baseType: !43, size: 64)
!43 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !26, size: 64)
!44 = !DIDerivedType(tag: DW_TAG_member, name: "ub", scope: !12, file: !12, baseType: !43, size: 64, offset: 64)
!45 = !DIDerivedType(tag: DW_TAG_member, name: "lb", scope: !12, file: !12, baseType: !43, size: 64, offset: 128)
!46 = !DILocation(line: 11, column: 40, scope: !20)
!47 = !DILocation(line: 11, column: 43, scope: !20)
!48 = !DILocalVariable(name: "vi", scope: !20, file: !12, line: 11, type: !49)
!49 = !DIDerivedType(tag: DW_TAG_volatile_type, baseType: !18)
!50 = !DILocation(line: 11, column: 60, scope: !20)
!51 = !DILocalVariable(name: "i", scope: !20, file: !12, line: 11, type: !11)
!52 = !DILocation(line: 11, column: 83, scope: !20)
!53 = !DILocation(line: 11, column: 93, scope: !20)
!54 = !DILocation(line: 11, column: 85, scope: !20)
!55 = !DILocation(line: 12, column: 13, scope: !20)
!56 = !DILocation(line: 12, column: 4, scope: !20)
!57 = !DILocation(line: 12, column: 8, scope: !20)
!58 = !{!"bounds-safety-check-ptr-lt-upper-bound"}
!59 = !{!"branch_weights", i32 1048575, i32 1}
!60 = !{!"bounds-safety-check-ptr-ge-lower-bound"}
!61 = !DILocation(line: 12, column: 3, scope: !20)
!62 = !DILocation(line: 12, column: 12, scope: !20)
!63 = !DILocation(line: 12, column: 1, scope: !20)
!64 = !DILocation(line: 12, column: 15, scope: !20)
!65 = !DILocation(line: 13, column: 1, scope: !20)
!66 = !DILocation(line: 0, scope: !20)
