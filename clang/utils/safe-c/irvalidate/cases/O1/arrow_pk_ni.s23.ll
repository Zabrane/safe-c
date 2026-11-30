; ModuleID = 'arrow_pk_ni.c'
source_filename = "arrow_pk_ni.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

%struct.P = type { i32, i32 }

@.src = private unnamed_addr constant [14 x i8] c"arrow_pk_ni.c\00", align 1
@.str = private unnamed_addr constant [68 x i8] c"Undefined Behavior Sanitizer: Alignment, null, or object-size error\00", align 1
@safec.check = private unnamed_addr constant { ptr, ptr, i32, i32 } { ptr @.src, ptr @.str, i32 3, i32 96 }
@0 = private unnamed_addr constant [26 x i8] c"panicked at %s:%u:%u:\0A%s\0A\00", align 1
@1 = private unnamed_addr constant [51 x i8] c"panicked in '%s' (build with -g for the line):\0A%s\0A\00", align 1
@__const.main.a = private unnamed_addr constant [2 x %struct.P] [%struct.P { i32 1, i32 2 }, %struct.P { i32 3, i32 4 }], align 4
@.str.2 = private unnamed_addr constant [4 x i8] c"%d\0A\00", align 1, !dbg !0
@__safec_type_differs_or_defined_without_safe_c.get.AAC38A3BC7EF50E3 = weak_odr local_unnamed_addr constant i8 0
@__safec_type_differs_or_defined_without_safe_c.get.struct.P.DAA7AD3976670B38 = weak_odr local_unnamed_addr constant i8 0
@__safec_type_differs_or_defined_without_safe_c.main.F9B2E0A5F5F1F6F7 = weak_odr local_unnamed_addr constant i8 0

; Function Attrs: noinline nounwind ssp uwtable(sync)
define i32 @get(i32 %n, ptr nofree noundef readonly captures(address_is_null) %p, i32 noundef %k) local_unnamed_addr #0 !dbg !24 {
entry:
    #dbg_value(i32 poison, !35, !DIExpression(), !38)
    #dbg_value(ptr %p, !36, !DIExpression(), !38)
    #dbg_value(i32 %k, !37, !DIExpression(), !38)
  %.not = icmp eq ptr %p, null, !dbg !39
  br i1 %.not, label %safec.panic, label %cont3, !dbg !39, !prof !40, !nosanitize !41

cont3:                                            ; preds = %entry
  %idx.ext1 = sext i32 %k to i64, !dbg !39
  %add.ptr2 = getelementptr inbounds [8 x i8], ptr %p, i64 %idx.ext1, !dbg !39
  %y = getelementptr inbounds nuw i8, ptr %add.ptr2, i64 4, !dbg !39
  %0 = load i32, ptr %y, align 4, !dbg !42, !tbaa !43
  ret i32 %0, !dbg !45

safec.panic:                                      ; preds = %entry
  tail call void @__safec_panic_at(ptr nonnull @safec.check) #7, !dbg !38
  unreachable
}

; Function Attrs: cold noinline noreturn nounwind
define linkonce_odr hidden void @__safec_panic_at(ptr %0) local_unnamed_addr #1 {
  %2 = load ptr, ptr %0, align 8
  %3 = getelementptr inbounds nuw i8, ptr %0, i64 8
  %4 = load ptr, ptr %3, align 8
  %5 = getelementptr inbounds nuw i8, ptr %0, i64 16
  %6 = load i32, ptr %5, align 8
  %7 = getelementptr inbounds nuw i8, ptr %0, i64 20
  %8 = load i32, ptr %7, align 4
  %9 = tail call i32 @fflush(ptr null)
  %.not = icmp eq i32 %6, 0
  br i1 %.not, label %in, label %at

at:                                               ; preds = %1
  %10 = tail call i32 (i32, ptr, ...) @dprintf(i32 2, ptr nonnull @0, ptr %2, i32 %6, i32 %8, ptr %4) #8
  br label %stop

in:                                               ; preds = %1
  %11 = tail call i32 (i32, ptr, ...) @dprintf(i32 2, ptr nonnull @1, ptr %2, ptr %4) #8
  br label %stop

stop:                                             ; preds = %in, %at
  tail call void @llvm.trap() #9
  unreachable
}

; Function Attrs: nofree nounwind
declare noundef i32 @fflush(ptr noundef captures(none)) local_unnamed_addr #2

declare i32 @dprintf(i32, ptr, ...) local_unnamed_addr

; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
declare void @llvm.trap() #3

; Function Attrs: nounwind ssp uwtable(sync)
define noundef i32 @main(i32 noundef %argc, ptr nofree noundef readnone captures(none) %argv) local_unnamed_addr #4 !dbg !46 {
entry:
  %a = alloca [2 x %struct.P], align 4
    #dbg_value(i32 %argc, !53, !DIExpression(), !59)
    #dbg_value(ptr %argv, !54, !DIExpression(), !59)
  call void @llvm.lifetime.start.p0(ptr nonnull %a), !dbg !60
    #dbg_declare(ptr %a, !55, !DIExpression(), !61)
  call void @llvm.memcpy.p0.p0.i64(ptr noundef nonnull align 4 dereferenceable(16) %a, ptr noundef nonnull align 4 dereferenceable(16) @__const.main.a, i64 16, i1 false), !dbg !62
  %call = call i32 @get(i32 poison, ptr noundef nonnull %a, i32 noundef %argc), !dbg !63
  %call11 = call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str.2, i32 noundef %call), !dbg !64
  call void @llvm.lifetime.end.p0(ptr nonnull %a), !dbg !65
  ret i32 0, !dbg !66
}

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(ptr captures(none)) #5

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #5

; Function Attrs: nofree nounwind
declare !dbg !67 noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #6

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(ptr captures(none)) #5

attributes #0 = { noinline nounwind ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { cold noinline noreturn nounwind }
attributes #2 = { nofree nounwind }
attributes #3 = { cold noreturn nounwind memory(inaccessiblemem: write) }
attributes #4 = { nounwind ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #5 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #6 = { nofree nounwind "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #7 = { noreturn nounwind }
attributes #8 = { nounwind }
attributes #9 = { noreturn }

!llvm.module.flags = !{!8, !9, !10, !11, !12, !13, !14, !15}
!llvm.dbg.cu = !{!16}
!llvm.ident = !{!18}
!llvm.errno.tbaa = !{!19}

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
!16 = distinct !DICompileUnit(language: DW_LANG_C11, file: !2, producer: "clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 6b917858fbd64956ecf2a69758d93dc4d072ca0f)", isOptimized: true, runtimeVersion: 0, emissionKind: FullDebug, globals: !17, splitDebugInlining: false, nameTableKind: Apple, sysroot: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk", sdk: "MacOSX.sdk")
!17 = !{!0}
!18 = !{!"clang version 24.0.0git (git@github.com:safe-c-project/safe-c.git 6b917858fbd64956ecf2a69758d93dc4d072ca0f)"}
!19 = !{!20, !21, i64 0}
!20 = !{!"__libc_errno", !21, i64 0}
!21 = !{!"int", !22, i64 0}
!22 = !{!"omnipotent char", !23, i64 0}
!23 = !{!"Simple C/C++ TBAA"}
!24 = distinct !DISubprogram(name: "get", scope: !2, file: !2, line: 3, type: !25, scopeLine: 3, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !16, retainedNodes: !34, keyInstructions: true)
!25 = !DISubroutineType(types: !26)
!26 = !{!27, !27, !28, !27}
!27 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!28 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::n", scope: !2, file: !2, baseType: !29)
!29 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !30, size: 64)
!30 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "P", file: !2, line: 2, size: 64, elements: !31)
!31 = !{!32, !33}
!32 = !DIDerivedType(tag: DW_TAG_member, name: "x", scope: !30, file: !2, line: 2, baseType: !27, size: 32)
!33 = !DIDerivedType(tag: DW_TAG_member, name: "y", scope: !30, file: !2, line: 2, baseType: !27, size: 32, offset: 32)
!34 = !{!35, !36, !37}
!35 = !DILocalVariable(name: "n", arg: 1, scope: !24, file: !2, line: 3, type: !27)
!36 = !DILocalVariable(name: "p", arg: 2, scope: !24, file: !2, line: 3, type: !28)
!37 = !DILocalVariable(name: "k", arg: 3, scope: !24, file: !2, line: 3, type: !27)
!38 = !DILocation(line: 0, scope: !24)
!39 = !DILocation(line: 3, column: 96, scope: !24)
!40 = !{!"branch_weights", i32 1, i32 1048575}
!41 = !{}
!42 = !DILocation(line: 3, column: 96, scope: !24, atomGroup: 1, atomRank: 2)
!43 = !{!44, !21, i64 4}
!44 = !{!"P", !21, i64 0, !21, i64 4}
!45 = !DILocation(line: 3, column: 80, scope: !24, atomGroup: 1, atomRank: 1)
!46 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 4, type: !47, scopeLine: 4, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !16, retainedNodes: !52, keyInstructions: true)
!47 = !DISubroutineType(types: !48)
!48 = !{!27, !27, !49}
!49 = !DIDerivedType(tag: DW_TAG_typedef, name: "__bounds_safety::counted_by::argc", scope: !2, file: !2, baseType: !50)
!50 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !51, size: 64)
!51 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !4, size: 64)
!52 = !{!53, !54, !55}
!53 = !DILocalVariable(name: "argc", arg: 1, scope: !46, file: !2, line: 4, type: !27)
!54 = !DILocalVariable(name: "argv", arg: 2, scope: !46, file: !2, line: 4, type: !49)
!55 = !DILocalVariable(name: "a", scope: !46, file: !2, line: 4, type: !56)
!56 = !DICompositeType(tag: DW_TAG_array_type, baseType: !30, size: 128, elements: !57)
!57 = !{!58}
!58 = !DISubrange(count: 2)
!59 = !DILocation(line: 0, scope: !46)
!60 = !DILocation(line: 4, column: 47, scope: !46)
!61 = !DILocation(line: 4, column: 56, scope: !46)
!62 = !DILocation(line: 4, column: 56, scope: !46, atomGroup: 1, atomRank: 1)
!63 = !DILocation(line: 4, column: 93, scope: !46)
!64 = !DILocation(line: 4, column: 78, scope: !46)
!65 = !DILocation(line: 4, column: 121, scope: !46)
!66 = !DILocation(line: 4, column: 111, scope: !46, atomGroup: 3, atomRank: 1)
!67 = !DISubprogram(name: "printf", scope: !68, file: !68, line: 34, type: !69, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!68 = !DIFile(filename: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/usr/include/_printf.h", directory: "", checksumkind: CSK_MD5, checksum: "2d37517bd0342aa326aa1d3660ad4ab4")
!69 = !DISubroutineType(types: !70)
!70 = !{!27, !71, null}
!71 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !51)
