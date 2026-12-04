// safec-migrate: add Safe C annotations to C source, from facts ClangIR proves.
//
//   bun migrate.ts [--dry-run] [--cc <clang>] <compile flags> file.c ...
//
// Each file is compiled as plain C with -mllvm -safe-c-infer-bounds
// (clang/lib/CIR/FrontendAction/SafeCInferBounds.cpp), which prints one
// 'safec-infer:' line per declaration to annotate. The edits are applied in
// place (run it on a clean git tree and review the diff), and every edited
// file gets a fallback so that other compilers see nothing:
//   #ifndef __counted_by / #define __counted_by(N) / #endif
// Under -fsafe-c, safec.h is included first and defines the real one.
import { readFileSync, writeFileSync } from "fs";
import { resolve } from "path";

// bun drops a bare "--", so options are told apart by name, not position.
const args = process.argv.slice(2).filter(a => a !== "--");
const dry = args.includes("--dry-run");
const ccAt = args.indexOf("--cc");
const CC = ccAt >= 0 ? args[ccAt + 1] : resolve(import.meta.dir, "../../../../build.noindex/bin/clang");
const rest = args.filter((a, i) => a !== "--dry-run" && a !== "--cc" && !(ccAt >= 0 && i === ccAt + 1));
const files = rest.filter(a => /\.c$/.test(a));
const flags = rest.filter(a => !/\.c$/.test(a));
if (!files.length) {
  console.error("usage: bun migrate.ts [--dry-run] [--cc clang] <flags> file.c ...");
  process.exit(2);
}

const LINE = /^safec-infer: (.+):(\d+):(\d+) (\S+) (\S+) (__counted_by\(\d+\))$/;
type Edit = { file: string; line: number; col: number; fn: string; param: string; text: string };
const edits = new Map<string, Edit>();

for (const f of files) {
  const p = Bun.spawnSync([CC, "-fsyntax-only", "-mllvm", "-safe-c-infer-bounds", ...flags, f]);
  if (p.exitCode !== 0) {
    console.error(`skipped ${f}: it does not compile as plain C\n${p.stderr.toString().split("\n").slice(0, 3).join("\n")}`);
    continue;
  }
  for (const l of p.stdout.toString().split("\n")) {
    const m = LINE.exec(l);
    if (!m) continue;
    const e = { file: resolve(m[1]), line: +m[2], col: +m[3], fn: m[4], param: m[5], text: m[6] };
    edits.set(`${e.file}:${e.line}:${e.col}`, e);
  }
}

const byFile = new Map<string, Edit[]>();
for (const e of edits.values()) byFile.set(e.file, [...(byFile.get(e.file) ?? []), e]);

const GUARD = "#ifndef __counted_by\n#define __counted_by(N)\n#endif\n";
let n = 0;
for (const [file, es] of byFile) {
  const lines = readFileSync(file, "utf8").split("\n");
  // Right to left, so earlier columns on the same line stay valid.
  es.sort((a, b) => b.line - a.line || b.col - a.col);
  for (const e of es) {
    const L = lines[e.line - 1];
    // The column is in bytes; the name must be there, or the file changed.
    if (L.slice(e.col - 1, e.col - 1 + e.param.length) !== e.param) {
      console.error(`${file}:${e.line}:${e.col}: '${e.param}' not found there, skipped`);
      continue;
    }
    lines[e.line - 1] = L.slice(0, e.col - 1) + e.text + " " + L.slice(e.col - 1);
    console.log(`${file}:${e.line}: ${e.fn}(${e.param}): ${e.text}`);
    n++;
  }
  let out = lines.join("\n");
  if (!out.includes("#ifndef __counted_by")) out = GUARD + out;
  if (!dry) writeFileSync(file, out);
}
console.log(`${n} annotations in ${byFile.size} files${dry ? " (dry run, nothing written)" : ""}`);
