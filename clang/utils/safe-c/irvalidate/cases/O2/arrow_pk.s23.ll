; ModuleID = 'arrow_pk.c'
source_filename = "arrow_pk.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx26.0.0"

@.str = private unnamed_addr constant [4 x i8] c"%d\0A\00", align 1, !dbg !0
@__safec_type_differs_or_defined_without_safe_c.main.889BABC64C60F8BF = weak_odr local_unnamed_addr constant i8 0

; Function Attrs: nofree nounwind ssp uwtable(sync)
define noundef i32 @main() local_unnamed_addr #0 !dbg !24 {
entry:
    #dbg_declare(ptr poison, !29, !DIExpression(DW_OP_LLVM_fragment, 0, 96), !37)
    #dbg_value(i32 4, !29, !DIExpression(DW_OP_LLVM_fragment, 96, 32), !38)
  %call11 = tail call i32 (ptr, ...) @printf(ptr noundef nonnull dereferenceable(1) @.str, i32 noundef 4), !dbg !39
  ret i32 0, !dbg !40
}

; Function Attrs: nofree nounwind
declare !dbg !41 noundef i32 @printf(ptr noundef readonly captures(none), ...) local_unnamed_addr #1

attributes #0 = { nofree nounwind ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "probe-stack"="inline-asm" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
attributes #1 = { nofree nounwind "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }

!llvm.module.flags = !{!8, !9, !10, !11, !12, !13, !14, !15}
!llvm.dbg.cu = !{!16}
!llvm.ident = !{!18}
!llvm.errno.tbaa = !{!19}

!0 = !DIGlobalVariableExpression(var: !1, expr: !DIExpression())
!1 = distinct !DIGlobalVariable(scope: null, file: !2, line: 4, type: !3, isLocal: true, isDefinition: true)
!2 = !DIFile(filename: "arrow_pk.c", directory: "/private/tmp/claude-501/-Users-csmith-git/aa11a307-c107-40be-b345-6f6a255c77fe/scratchpad/validator/cases", checksumkind: CSK_MD5, checksum: "197b9e42f0dcdffb1115a4d9360a7820")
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
!24 = distinct !DISubprogram(name: "main", scope: !2, file: !2, line: 4, type: !25, scopeLine: 4, flags: DIFlagPrototyped | DIFlagAllCallsDescribed, spFlags: DISPFlagDefinition | DISPFlagOptimized, unit: !16, retainedNodes: !28, keyInstructions: true)
!25 = !DISubroutineType(types: !26)
!26 = !{!27}
!27 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
!28 = !{!29}
!29 = !DILocalVariable(name: "a", scope: !24, file: !2, line: 4, type: !30)
!30 = !DICompositeType(tag: DW_TAG_array_type, baseType: !31, size: 128, elements: !35)
!31 = distinct !DICompositeType(tag: DW_TAG_structure_type, name: "P", file: !2, line: 2, size: 64, elements: !32)
!32 = !{!33, !34}
!33 = !DIDerivedType(tag: DW_TAG_member, name: "x", scope: !31, file: !2, line: 2, baseType: !27, size: 32)
!34 = !DIDerivedType(tag: DW_TAG_member, name: "y", scope: !31, file: !2, line: 2, baseType: !27, size: 32, offset: 32)
!35 = !{!36}
!36 = !DISubrange(count: 2)
!37 = !DILocation(line: 4, column: 27, scope: !24)
!38 = !DILocation(line: 0, scope: !24)
!39 = !DILocation(line: 4, column: 49, scope: !24)
!40 = !DILocation(line: 4, column: 79, scope: !24, atomGroup: 3, atomRank: 1)
!41 = !DISubprogram(name: "printf", scope: !42, file: !42, line: 34, type: !43, flags: DIFlagPrototyped, spFlags: DISPFlagOptimized)
!42 = !DIFile(filename: "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/usr/include/_printf.h", directory: "", checksumkind: CSK_MD5, checksum: "2d37517bd0342aa326aa1d3660ad4ab4")
!43 = !DISubroutineType(types: !44)
!44 = !{!27, !45, null}
!45 = !DIDerivedType(tag: DW_TAG_restrict_type, baseType: !46)
!46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: !4, size: 64)
