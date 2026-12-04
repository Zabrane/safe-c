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

// Lines from SafeCInferBounds.cpp; see its header for what each means.
const PARAM = /^safec-param: (\S+) (\d+) (.+):(\d+):(\d+) (\S+)$/;
const NEED = /^safec-need: (\S+) (\d+) (\d+)$/;
const PASS = /^safec-pass: (\S+) (\d+) (\S+) (\d+)$/;
const ADDR = /^safec-address-taken: (\S+)$/;
const DEFINED = /^safec-defined: (\S+)$/;
const defined = new Set<string>();
const ARG = /^safec-arg: (\S+) (\d+) (param (\S+) (\d+)|local|array (\d+)|other) (\S+)$/;
type Arg = { kind: "param" | "local" | "array" | "other"; caller?: string; n?: number; at: string };
const callArgs = new Map<string, Arg[]>(); // callee "fn j" -> what each call passes
type Place = { file: string; line: number; col: number; name: string };
const places = new Map<string, Map<string, Place>>(); // "fn i" -> places
const need = new Map<string, number>();
const passes: [string, string][] = []; // [caller "fn i", callee "fn j"]
const addressTaken = new Set<string>();

for (const f of files) {
  const p = Bun.spawnSync([CC, "-fsyntax-only", "-mllvm", "-safe-c-infer-bounds", ...flags, f]);
  if (p.exitCode !== 0) {
    console.error(`skipped ${f}: it does not compile as plain C\n${p.stderr.toString().split("\n").slice(0, 3).join("\n")}`);
    continue;
  }
  for (const l of p.stdout.toString().split("\n")) {
    let m;
    if ((m = PARAM.exec(l))) {
      const k = `${m[1]} ${m[2]}`;
      const pl = { file: resolve(m[3]), line: +m[4], col: +m[5], name: m[6] };
      if (!places.has(k)) places.set(k, new Map());
      places.get(k)!.set(`${pl.file}:${pl.line}:${pl.col}`, pl);
    } else if ((m = NEED.exec(l))) {
      const k = `${m[1]} ${m[2]}`;
      need.set(k, Math.max(need.get(k) ?? 0, +m[3]));
    } else if ((m = PASS.exec(l))) {
      passes.push([`${m[1]} ${m[2]}`, `${m[3]} ${m[4]}`]);
    } else if ((m = DEFINED.exec(l))) {
      defined.add(m[1]);
    } else if ((m = ADDR.exec(l))) {
      addressTaken.add(m[1]);
    } else if ((m = ARG.exec(l))) {
      const k = `${m[1]} ${m[2]}`;
      const a: Arg = m[4] ? { kind: "param", caller: `${m[4]} ${m[5]}`, at: m[7] }
        : m[6] ? { kind: "array", n: +m[6], at: m[7] }
        : { kind: m[3] as "local" | "other", at: m[7] };
      callArgs.set(k, [...(callArgs.get(k) ?? []), a]);
    }
  }
}

// A parameter is annotated if it has places to write to, its function's
// type may change, and every call can pass that many elements. Passing one on
// to an annotated parameter needs at least that count, so needs flow from
// callees to callers; a parameter some call cannot satisfy is blocked, which
// can block others, so both repeat until nothing changes.
const own = new Map(need);
const blocked = new Set<string>();
const fnOf = (k: string) => k.slice(0, k.lastIndexOf(" "));
const writable = (k: string) => places.has(k) && !addressTaken.has(fnOf(k)) && !blocked.has(k);
const tooSmall = new Map<string, string>(); // possible bugs, by call site
// Passed to a function outside the project: how much it reads is unknown.
for (const [caller, callee] of passes) if (!defined.has(fnOf(callee))) blocked.add(caller);
for (;;) {
  need.clear();
  for (const [k, n] of own) if (writable(k)) need.set(k, n);
  for (let changed = true; changed; ) {
    changed = false;
    for (const [caller, callee] of passes) {
      const n = need.get(callee) ?? 0;
      if (!writable(caller) || n <= (need.get(caller) ?? 0)) continue;
      need.set(caller, n);
      changed = true;
    }
  }
  let grew = false;
  for (const [k, n] of need) {
    if (n < 2) continue;
    for (const a of callArgs.get(k) ?? []) {
      const ok = a.kind === "local" ||
        (a.kind === "param" && writable(a.caller!) && (need.get(a.caller!) ?? 0) >= n) ||
        (a.kind === "array" && a.n! >= n);
      if (a.kind === "array" && a.n! < n)
        tooSmall.set(a.at, `${fnOf(k)} indexes its parameter up to ${n - 1}, but is passed an array of ${a.n}`);
      if (!ok) { blocked.add(k); grew = true; break; }
    }
  }
  if (!grew) break;
}
for (const [at, why] of tooSmall) console.log(`possible bug: ${at}: ${why.replace(/^\S*#/, "")}`);
if (blocked.size) console.log(`${blocked.size} parameters left alone: a call cannot pass enough elements`);

type Edit = Place & { fn: string; text: string };
const edits: Edit[] = [];
let skippedAddr = 0;
for (const [k, n] of need) {
  // Index 0 alone is what an unannotated pointer already allows.
  if (n < 2 || !places.has(k)) continue;
  if (!writable(k)) { if (addressTaken.has(fnOf(k))) skippedAddr++; continue; }
  for (const pl of places.get(k)!.values()) edits.push({ ...pl, fn: k.slice(0, k.lastIndexOf(" ")), text: `__counted_by(${n})` });
}
if (skippedAddr) console.log(`${skippedAddr} parameters left alone: their function is used as a pointer`);
const byFile = new Map<string, Edit[]>();
for (const e of edits) byFile.set(e.file, [...(byFile.get(e.file) ?? []), e]);

const GUARD = "#ifndef __counted_by\n#define __counted_by(N)\n#endif\n";
let n = 0;
for (const [file, es] of byFile) {
  const lines = readFileSync(file, "utf8").split("\n");
  // Right to left, so earlier columns on the same line stay valid.
  es.sort((a, b) => b.line - a.line || b.col - a.col);
  for (const e of es) {
    const L = lines[e.line - 1];
    // The column is in bytes; the name must be there, or the file changed.
    if (L.slice(e.col - 1, e.col - 1 + e.name.length) !== e.name) {
      console.error(`${file}:${e.line}:${e.col}: '${e.name}' not found there, skipped`);
      continue;
    }
    lines[e.line - 1] = L.slice(0, e.col - 1) + e.text + " " + L.slice(e.col - 1);
    console.log(`${file}:${e.line}: ${e.fn.slice(e.fn.indexOf("#") + 1)}(${e.name}): ${e.text}`);
    n++;
  }
  let out = lines.join("\n");
  if (!out.includes("#ifndef __counted_by")) out = GUARD + out;
  if (!dry) writeFileSync(file, out);
}
console.log(`${n} annotations in ${byFile.size} files${dry ? " (dry run, nothing written)" : ""}`);
