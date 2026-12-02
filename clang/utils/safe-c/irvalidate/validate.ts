// Independent spatial-safety validator for Safe C -O0 LLVM IR (textual .ll).
// For every load/store/mem* access it finds the root object of the address
// (through GEP chains) and the byte offset as a linear form, then demands
// either a constant in-range offset into an alloca/global, or dominating
// guard branches to a panic/trap block that compare the access against the
// bounds of the wide pointer (or object) the address came from.
// Usage: bun validate.ts [--json] [--verbose] f.ll...
import { readFileSync } from "fs";

type Lin = { c: number; t: Map<string, number> }; // c + sum(coeff * atom)
type Root =
  | { kind: "obj"; name: string; size: number | null } // alloca or global
  | { kind: "wide"; slot: string; wtype: string; load: string } // load of wide.field0
  | { kind: "single"; name: string; why: string }
  | { kind: "unknown"; why: string };
type Addr = { root: Root; off: Lin } | { err: string };
type Inst = { name?: string; text: string; op: string; dbg?: string; line: number };
type Block = { name: string; insts: Inst[]; succs: string[]; preds: string[] };

const args = process.argv.slice(2);
const JSONOUT = args.includes("--json");
const VERBOSE = args.includes("--verbose");
const files = args.filter((a) => !a.startsWith("--"));

// ---------- type layout ----------
let structs = new Map<string, string>();
function splitTop(s: string): string[] {
  const out: string[] = [];
  let d = 0, cur = "";
  for (const ch of s) {
    if ("([{<".includes(ch)) d++;
    if (")]}>".includes(ch)) d--;
    if (ch === "," && d === 0) { out.push(cur.trim()); cur = ""; } else cur += ch;
  }
  if (cur.trim()) out.push(cur.trim());
  return out;
}
function layout(t: string): { size: number; align: number; fields?: number[]; elem?: string } {
  t = t.trim();
  const prim: Record<string, [number, number]> = {
    i1: [1, 1], i8: [1, 1], i16: [2, 2], i32: [4, 4], i64: [8, 8], i128: [16, 16],
    ptr: [8, 8], half: [2, 2], float: [4, 4], double: [8, 8], fp128: [16, 16], x86_fp80: [16, 16],
  };
  if (prim[t]) return { size: prim[t][0], align: prim[t][1] };
  const im = t.match(/^i(\d+)$/);
  if (im) { let n = 1; while (n * 8 < +im[1]) n *= 2; return { size: Math.ceil(+im[1] / 8), align: Math.min(n, 16) }; } // store size of iN
  let m = t.match(/^\[(\d+) x (.*)\]$/);
  if (m) { const e = layout(m[2]); return { size: +m[1] * e.size, align: e.align, elem: m[2] }; }
  m = t.match(/^<(\d+) x (.*)>$/);
  if (m) { const e = layout(m[2]); const s = +m[1] * e.size; return { size: s, align: s, elem: m[2] }; }
  if (t.startsWith("%")) {
    const body = structs.get(t);
    if (body === undefined) throw new Error("unknown type " + t);
    return layout(body);
  }
  const packed = t.startsWith("<{");
  m = t.match(/^<?\{(.*)\}>?$/);
  if (m) {
    const fs = m[1].trim() ? splitTop(m[1]) : [];
    let off = 0, al = 1; const fields: number[] = [];
    for (const f of fs) {
      const l = layout(f);
      const a = packed ? 1 : l.align;
      off = Math.ceil(off / a) * a; fields.push(off); off += l.size; al = Math.max(al, a);
    }
    return { size: Math.ceil(off / al) * al, align: al, fields: fs.map((_, i) => fields[i]).concat([]), elem: undefined, ...{ ftypes: fs } } as any;
  }
  throw new Error("cannot lay out type " + t);
}

// ---------- linear forms ----------
const lin = (c: number, t?: Map<string, number>): Lin => ({ c, t: t ?? new Map() });
function addLin(a: Lin, b: Lin, k = 1): Lin {
  const t = new Map(a.t);
  for (const [v, x] of b.t) { const n = (t.get(v) ?? 0) + k * x; if (n) t.set(v, n); else t.delete(v); }
  return { c: a.c + k * b.c, t };
}
const sameTerms = (a: Lin, b: Lin) => a.t.size === b.t.size && [...a.t].every(([v, x]) => b.t.get(v) === x);
const linStr = (l: Lin) => [l.c, ...[...l.t].map(([v, x]) => `${x}*${v}`)].join("+");

// ---------- per-file state ----------
type Def = { text: string; op: string };
let globals = new Map<string, number | null>();
let dbgLocs = new Map<string, string>();
let defs = new Map<string, Def>();

function parseValue(v: string): { kind: "ssa" | "global" | "const" | "cexpr" | "other"; s: string } {
  v = v.trim();
  if (v.startsWith("%")) return { kind: "ssa", s: v };
  if (v.startsWith("@")) return { kind: "global", s: v };
  if (/^-?\d+$/.test(v)) return { kind: "const", s: v };
  if (v.startsWith("getelementptr")) return { kind: "cexpr", s: v };
  return { kind: "other", s: v };
}
// strip "i64 " / "ptr align 4 " / "ptr noundef " type prefix from an operand
function stripTy(op: string): string {
  const toks = op.trim().split(/\s+/);
  let i = 1;
  while (i < toks.length - 1 && /^(align|noundef|nonnull|readonly|writeonly|nocapture|\d+|dereferenceable\(\d+\)|captures\(.*\))$/.test(toks[i])) i++;
  return toks.slice(i).join(" ");
}

// Decompose a GEP (instruction text or constexpr body) into base + offset.
function gepParts(body: string): { base: string; off: Lin } | { err: string } {
  body = body.replace(/^getelementptr\s+/, "").replace(/^((inbounds|nuw|nusw|inrange\(\S+\))\s+)*/, "");
  if (body.startsWith("(")) body = body.replace(/^\(/, "").replace(/\)$/, "");
  const ops = splitTop(body);
  const srcTy = ops[0];
  const base = stripTy(ops[1]);
  let off = lin(0);
  let cur = srcTy;
  for (let i = 2; i < ops.length; i++) {
    const idx = stripTy(ops[i]);
    const iv = parseValue(idx);
    if (i === 2) {
      const sz = layout(cur).size;
      if (iv.kind === "const") off = addLin(off, lin(+iv.s * sz));
      else if (iv.kind === "ssa") off = addLin(off, lin(0, new Map([[atom(iv.s), sz]])));
      else return { err: "gep index " + idx };
      continue;
    }
    const L: any = layout(cur);
    if (L.ftypes) {
      if (iv.kind !== "const") return { err: "non-const struct index" };
      off = addLin(off, lin(L.fields[+iv.s])); cur = L.ftypes[+iv.s];
    } else if (L.elem) {
      const esz = layout(L.elem).size;
      if (iv.kind === "const") off = addLin(off, lin(+iv.s * esz));
      else if (iv.kind === "ssa") off = addLin(off, lin(0, new Map([[atom(iv.s), esz]])));
      else return { err: "gep index " + idx };
      cur = L.elem;
    } else return { err: "gep into scalar" };
  }
  return { base, off };
}
// sext/zext/trunc of an index are looked through so that two GEPs indexing
// with %idxprom and with %5 compare equal.
function atom(v: string): string {
  for (let k = 0; k < 8; k++) {
    const d = defs.get(v);
    if (!d || !/^(sext|zext)$/.test(d.op)) break;
    const m = d.text.match(/(?:sext|zext)\s+\S+\s+(%[\w.$-]+)\s+to/);
    if (!m) break;
    v = m[1];
  }
  return v;
}

const WIDE_FIELD = /getelementptr inbounds nuw (%"__bounds_safety::wide_ptr[^"]*"), ptr (%[\w.$"-]+), i32 0, i32 (\d)/;
function wideFieldOf(addr: string): { slot: string; wtype: string; field: number } | null {
  const d = defs.get(addr);
  if (d && d.op === "getelementptr") {
    const m = d.text.match(WIDE_FIELD);
    if (m) return { slot: m[2], wtype: m[1], field: +m[3] };
  }
  const a = defs.get(addr); // slot itself = field 0
  if (a && a.op === "alloca" && a.text.includes("__bounds_safety::wide_ptr")) {
    const m = a.text.match(/alloca (%"[^"]*")/);
    return { slot: addr, wtype: m ? m[1] : "?", field: 0 };
  }
  return null;
}

function resolve(v: string, depth = 0): Addr {
  if (depth > 64) return { err: "gep chain too deep" };
  const pv = parseValue(v);
  if (pv.kind === "global") return { root: { kind: "obj", name: pv.s, size: globals.get(pv.s) ?? null }, off: lin(0) };
  if (pv.kind === "cexpr") {
    const g = gepParts(pv.s);
    if ("err" in g) return g;
    const r = resolve(g.base, depth + 1);
    return "err" in r ? r : { root: r.root, off: addLin(r.off, g.off) };
  }
  if (pv.kind !== "ssa") return { err: "address is " + v };
  const d = defs.get(pv.s);
  if (!d) return { root: { kind: "single", name: pv.s, why: "function argument" }, off: lin(0) };
  if (d.op === "getelementptr") {
    let g;
    try { g = gepParts(d.text.replace(/^.*?=\s*/, "").replace(/,\s*!.*$/, "")); } catch (e: any) { return { err: e.message }; }
    if ("err" in g) return g;
    const r = resolve(g.base, depth + 1);
    return "err" in r ? r : { root: r.root, off: addLin(r.off, g.off) };
  }
  if (d.op === "alloca") {
    const ops = splitTop(d.text.replace(/^.*?alloca\s+/, "").replace(/,\s*!.*$/, ""));
    let size: number | null = null;
    // "alloca T, i64 %n" (VLA) has no static size
    const cnt = ops[1] && !ops[1].startsWith("align") ? stripTy(ops[1]) : "1";
    try { if (/^\d+$/.test(cnt)) size = layout(ops[0]).size * +cnt; } catch { }
    return { root: { kind: "obj", name: pv.s, size }, off: lin(0) };
  }
  if (d.op === "load") {
    const m = d.text.match(/load ptr, ptr (%[\w.$"-]+)/);
    if (m) {
      const wf = wideFieldOf(m[1]);
      if (wf && wf.field === 0) {
        // Follow agg-temp copies back to the wide value the pointer came
        // from; stop at the deepest wide slot so its ub/lb can be matched.
        let slot = wf.slot;
        for (let k = 0; k < 32; k++) {
          const src = slotSource(slot, 0);
          if (!src) break;
          if (src.kind === "memcpy") { slot = src.v; continue; }
          const inner = resolve(src.v, depth + 1);
          // only look through a re-boxing that keeps the same bounds; a new
          // wide with narrower bounds (sub-object &s->arr) is its own root
          if (!("err" in inner) && inner.root.kind === "wide" && canonField(inner.root.slot, 1) === canonField(slot, 1) && canonField(inner.root.slot, 2) === canonField(slot, 2)) return inner;
          break;
        }
        return { root: { kind: "wide", slot, wtype: wf.wtype, load: pv.s }, off: lin(0) };
      }
      if (wf) return { err: "pointer loaded from wide bound field " + wf.field };
      return { root: { kind: "single", name: pv.s, why: "loaded pointer" }, off: lin(0) };
    }
    return { err: "load of non-ptr used as address" };
  }
  if (d.op === "call") return { root: { kind: "single", name: pv.s, why: "call result" }, off: lin(0) };
  return { root: { kind: "unknown", why: `address from ${d.op}` }, off: lin(0) };
}

// Writers of each wide slot field, collected per function. A field with
// exactly one writer (a field store, or a whole-slot memcpy) is forwarded.
// Not flow-sensitive: assumes the single writer precedes every read, which
// holds for clang's -O0 agg-temps; a slot written twice is never forwarded.
type Writer = { kind: "store" | "memcpy"; v: string; line: number; block: string };
let slotWriters = new Map<string, Writer[]>();
function slotSource(slot: string, field: number): Writer | null {
  const fw = slotWriters.get(`${slot}#${field}`) ?? [], ww = slotWriters.get(`${slot}#*`) ?? [];
  if (fw.length + ww.length === 1) return [...fw, ...ww][0];
  // copy-then-patch idiom: memcpy the whole wide, then overwrite one field
  // later in the same block
  if (fw.length === 1 && ww.length === 1 && ww[0].kind === "memcpy" && fw[0].block === ww[0].block && fw[0].line > ww[0].line) return fw[0];
  return null;
}
// Canonical name of a bound value: follows loads of wide fields through
// unique writers until reaching a non-wide SSA value or an unforwardable slot.
function canonKey(v: string, depth = 0): string {
  if (depth > 32) return v;
  const d = defs.get(v);
  const m = d?.op === "load" ? d.text.match(/load ptr, ptr (%[\w.$"-]+)/) : null;
  const wf = m && wideFieldOf(m[1]);
  if (!wf) return v;
  return canonField(wf.slot, wf.field, depth);
}
function canonField(slot: string, field: number, depth = 0): string {
  const s = slotSource(slot, field);
  if (!s || depth > 32) return `${slot}#${field}`;
  if (s.kind === "memcpy") return canonField(s.v, field, depth + 1);
  return canonKey(s.v, depth + 1);
}

function sameRoot(a: Root, b: Root): boolean {
  if (a.kind === "wide" && b.kind === "wide") return a.slot === b.slot;
  if (a.kind === "obj" && b.kind === "obj") return a.name === b.name;
  if (a.kind === "single" && b.kind === "single") return a.name === b.name;
  return false;
}
// Is U an upper bound for objects reached from root R? Returns the bound's
// offset from R's base where known (obj roots), or "wide" for a wide.ub load.
function upperBoundOK(r: Root, u: string): boolean {
  if (r.kind === "wide") return canonKey(u) === canonField(r.slot, 1);
  const a = resolve(u);
  if ("err" in a || !sameRoot(a.root, r) || a.off.t.size) return false;
  if (r.kind === "obj") return r.size !== null && a.off.c <= r.size;
  return false;
}
function lowerBoundOK(r: Root, l: string): boolean {
  if (r.kind === "wide") {
    if (canonKey(l) === canonField(r.slot, 2)) return true;
    // indexable (no lower field): the pointer itself is the lower bound
    if (!r.wtype.includes("bidi")) { const a = resolve(l); return !("err" in a) && sameRoot(a.root, r) && a.off.t.size === 0 && a.off.c >= 0; }
    return false;
  }
  const a = resolve(l);
  if ("err" in a || !sameRoot(a.root, r) || a.off.t.size) return false;
  return r.kind === "obj" && a.off.c >= 0;
}

// ---------- CFG / dominators ----------
function dominators(blocks: Block[]): Map<string, Set<string>> {
  const names = blocks.map((b) => b.name);
  const byName = new Map(blocks.map((b) => [b.name, b]));
  const dom = new Map<string, Set<string>>();
  for (const n of names) dom.set(n, new Set(n === names[0] ? [n] : names));
  let changed = true;
  while (changed) {
    changed = false;
    for (const n of names.slice(1)) {
      const preds = byName.get(n)!.preds;
      let s: Set<string> | null = null;
      for (const p of preds) { const dp = dom.get(p)!; s = s ? new Set([...s].filter((x) => dp.has(x))) : new Set(dp); }
      s = s ?? new Set();
      s.add(n);
      if (s.size !== dom.get(n)!.size) { dom.set(n, s); changed = true; }
    }
  }
  return dom;
}

type Fact = { pred: string; a: string; aAdd: Lin; b: string }; // a+aAdd pred b // a pred b holds
type Result = { file: string; fn: string; loc: string; inst: string; cat: string; why: string };
const results: Result[] = [];

function analyzeFile(path: string) {
  const text = readFileSync(path, "utf8");
  const lines = text.split("\n");
  structs = new Map(); globals = new Map(); dbgLocs = new Map();
  const files = new Map<string, string>(); const scopes = new Map<string, string>();
  for (const l of lines) {
    let m = l.match(/^(%[\w.$"-:]+|%"[^"]+") = type (.*)$/);
    if (m) { structs.set(m[1], m[2].trim()); continue; }
    m = l.match(/^(![0-9]+) = (?:distinct )?!(DILocation|DIFile|DISubprogram|DILexicalBlock\w*)\((.*)\)/);
    if (m) {
      if (m[2] === "DIFile") files.set(m[1], (m[3].match(/filename: "([^"]*)"/) || [])[1] ?? "?");
      else if (m[2] === "DILocation") dbgLocs.set(m[1], m[3]);
      else scopes.set(m[1], m[3]);
    }
  }
  for (const l of lines) {
    const m = l.match(/^(@[\w.$"-]+) = .*?(?:global|constant) (.*?)(?:, align \d+)?(?:, !.*)?$/);
    if (m) {
      // initializer follows the type; try progressively shorter prefixes
      const toks = m[2];
      let sz: number | null = null;
      for (let i = toks.length; i > 0 && sz === null; i--) {
        if (!/[\s]/.test(toks[i] ?? " ")) continue;
        try { sz = layout(toks.slice(0, i)).size; } catch { }
      }
      globals.set(m[1], sz);
    }
  }
  const locStr = (dbg?: string) => {
    if (!dbg) return "?";
    const d = dbgLocs.get(dbg);
    if (!d) return "?";
    const line = (d.match(/line: (\d+)/) || [])[1], col = (d.match(/column: (\d+)/) || [])[1];
    let sc = (d.match(/scope: (![0-9]+)/) || [])[1]; let file = "?";
    for (let k = 0; k < 10 && sc; k++) {
      const s = scopes.get(sc); if (!s) break;
      const f = (s.match(/file: (![0-9]+)/) || [])[1];
      if (f && files.has(f)) { file = files.get(f)!; break; }
      sc = (s.match(/scope: (![0-9]+)/) || [])[1];
    }
    return `${file.split("/").pop()}:${line}:${col}`;
  };

  for (let i = 0; i < lines.length; i++) {
    const hm = lines[i].match(/^define .*?@([\w.$"-]+)\(/);
    if (!hm) continue;
    const fn = hm[1];
    const blocks: Block[] = [];
    let cur: Block = { name: "entry0", insts: [], succs: [], preds: [] };
    defs = new Map();
    let first = true;
    for (i++; i < lines.length && lines[i] !== "}"; i++) {
      const l = lines[i];
      const lm = l.match(/^([\w.$-]+):/);
      if (lm) {
        if (!first || cur.insts.length) blocks.push(cur);
        cur = { name: lm[1], insts: [], succs: [], preds: [] }; first = false; continue;
      }
      first = false;
      const t = l.trim();
      if (!t || t.startsWith(";") || t.startsWith("#dbg")) continue;
      const am = t.match(/^(%[\w.$-]+|%"[^"]+") = (.*)$/);
      const body = am ? am[2] : t;
      let op = body.split(/\s+/)[0];
      if (op === "tail" || op === "musttail" || op === "notail") op = "call";
      const dbg = (t.match(/!dbg (![0-9]+)/) || [])[1];
      const inst: Inst = { name: am?.[1], text: t, op, dbg, line: i + 1 };
      if (am) defs.set(am[1], { text: t, op });
      cur.insts.push(inst);
      if (op === "br" || op === "switch") cur.succs = [...t.matchAll(/label %([\w.$-]+)/g)].map((x) => x[1]);
    }
    blocks.push(cur);
    if (blocks[0].name === "entry0" && blocks.length > 1 && blocks[0].insts.length === 0) blocks.shift();
    const byName = new Map(blocks.map((b) => [b.name, b]));
    for (const b of blocks) for (const s of b.succs) byName.get(s)?.preds.push(b.name);
    slotWriters = new Map();
    const addW = (k: string, w: Writer) => slotWriters.set(k, [...(slotWriters.get(k) ?? []), w]);
    for (const b of blocks) for (const inst of b.insts) {
      let m;
      if (inst.op === "store" && inst.text.startsWith("store ptr ") && (m = (() => { const o = splitTop(inst.text.slice(6).replace(/,\s*!.*$/, "")); return o[1]?.startsWith("ptr %") ? [null, stripTy(o[0]), stripTy(o[1])] : null; })())) {
        const wf = wideFieldOf(m[2]);
        if (wf) addW(`${wf.slot}#${wf.field}`, { kind: "store", v: m[1].trim(), line: inst.line, block: b.name });
      } else if (inst.op === "store" || inst.op === "call") {
        // any other write whose address is a wide slot (memcpy/memset/store of
        // the whole struct) makes the slot unforwardable unless it is a
        // whole-slot memcpy from another wide slot
        const mc = inst.text.match(/@llvm\.mem(cpy|move|set)[\w.]*\(ptr[^%]*(%[\w.$"-]+), ptr[^%@]*(%[\w.$"-]+)?/);
        const dst = mc ? mc[2] : inst.op === "store" ? (inst.text.match(/, ptr (%[\w.$"-]+)/) || [])[1] : undefined;
        if (!dst) continue;
        const wf = wideFieldOf(dst);
        if (!wf) continue;
        const src = mc && mc[1] !== "set" && mc[3] ? wideFieldOf(mc[3]) : null;
        if (src && src.field === 0 && dst === wf.slot) addW(`${wf.slot}#*`, { kind: "memcpy", v: src.slot, line: inst.line, block: b.name });
        else addW(`${wf.slot}#*`, { kind: "store", v: "<clobber>", line: inst.line, block: b.name });
      }
    }
    // panic blocks: end in unreachable after a panic/trap call
    const isPanic = (b?: Block) => !!b && b.insts.some((x) => /@__safec_panic_at|@llvm\.(ubsan)?trap|@__builtin_trap/.test(x.text)) && b.insts.at(-1)?.op === "unreachable";
    const dom = dominators(blocks);
    // facts established on entry to block C by a guard edge B->C
    // Facts come from ANY conditional branch into a single-predecessor block:
    // the validator does not need to know which branches are "checks", only
    // what is true at the access. Panic blocks are only counted for stats.
    const edgeFacts = new Map<string, Fact[]>();
    const defBlock = new Map<string, string>();
    for (const b of blocks) for (const x of b.insts) if (x.name) defBlock.set(x.name, b.name);
    const condFacts = (c: string, positive: boolean, depth = 0): Fact[] => {
      const d = defs.get(c);
      if (!d || depth > 16) return [];
      if (d.op === "and" && positive) {
        const m = d.text.match(/and i1 (%[\w.$-]+), (%[\w.$-]+)/);
        return m ? [...condFacts(m[1], true, depth + 1), ...condFacts(m[2], true, depth + 1)] : [];
      }
      if (d.op === "phi" && positive) {
        // short-circuit &&: phi i1 [false, ...], [%c, %X]: true means we came
        // from X with %c true, so X's facts and %c's facts hold
        const inc = [...d.text.matchAll(/\[\s*([^,\]]+),\s*%([\w.$-]+)\s*\]/g)].map((x) => [x[1].trim(), x[2]]);
        const live = inc.filter(([v]) => v !== "false");
        if (live.length !== 1 || !live[0][0].startsWith("%")) return [];
        return [...condFacts(live[0][0], true, depth + 1), ...factsAtEnd(live[0][1], depth + 1)];
      }
      let m: any = d.text.match(/icmp (\w+) ptr (.*)$/);
      let p: string, a: string, b: string, aAdd = lin(0);
      if (m) { const o = splitTop(m[2].replace(/,\s*!.*$/, "")); p = m[1]; a = o[0].trim(); b = o[1].trim(); }
      else {
        // len <= ptrtoaddr(U) - ptrtoaddr(X)  ==>  X + len <= U
        m = d.text.match(/icmp (\w+) i64 ([^,]+), ([^,]+?)(,|$)/);
        if (!m) return [];
        const diff = (v: string) => {
          const s = defs.get(v.trim());
          const sm = s?.text.match(/sub (?:nsw |nuw )*i64 (%[\w.$-]+), (%[\w.$-]+)/);
          if (!sm) return null;
          const cast = (x: string) => (defs.get(x)?.text.match(/ptrto(?:addr|int) ptr (%[\w.$-]+) to/) || [])[1];
          const u = cast(sm[1]), x = cast(sm[2]);
          return u && x ? { u, x } : null;
        };
        const lenLin = (v: string) => /^-?\d+$/.test(v.trim()) ? lin(+v.trim()) : lin(0, new Map([[atom(v.trim()), 1]]));
        let pp = m[1];
        if (!positive) pp = ({ ult: "uge", ule: "ugt", ugt: "ule", uge: "ult" } as any)[pp] ?? "?";
        const dl = diff(m[3]), dr = diff(m[2]);
        if (dl && pp === "ule") return [{ pred: "ule", a: dl.x, aAdd: lenLin(m[2]), b: dl.u }];
        if (dr && pp === "uge") return [{ pred: "ule", a: dr.x, aAdd: lenLin(m[3]), b: dr.u }];
        return [];
      }
      if (!positive) p = ({ ult: "uge", ule: "ugt", ugt: "ule", uge: "ult", eq: "ne", ne: "eq" } as any)[p] ?? "?";
      // normalise to a <= b / a < b
      if (p === "uge") return [{ pred: "ule", a: b, aAdd, b: a }];
      if (p === "ugt") return [{ pred: "ult", a: b, aAdd, b: a }];
      if (p === "ule" || p === "ult") return [{ pred: p, a, aAdd, b }];
      return [];
    };
    const pendingEdges: [string, string, boolean][] = [];
    for (const b of blocks) {
      const br = b.insts.at(-1);
      const m = br?.text.match(/^br i1 (%[\w.$-]+), label %([\w.$-]+), label %([\w.$-]+)/);
      if (!m) continue;
      const [_, c, tl, fl] = m;
      if (tl === fl) continue;
      for (const [succ, pos] of [[tl, true], [fl, false]] as [string, boolean][]) {
        if (isPanic(byName.get(succ))) continue;
        if (byName.get(succ)!.preds.length !== 1) continue; // fact holds only if the edge is the sole entry
        pendingEdges.push([succ, c, pos]);
      }
    }
    const memo = new Map<string, Fact[]>();
    function factsAtEnd(bn: string, depth = 0): Fact[] {
      if (memo.has(bn)) return memo.get(bn)!;
      if (depth > 16 || !dom.has(bn)) return [];
      memo.set(bn, []); // cycle guard
      const out = [...dom.get(bn)!].flatMap((d) => pendingEdges.filter((e) => e[0] === d).flatMap((e) => condFacts(e[1], e[2], depth + 1)));
      memo.set(bn, out);
      return out;
    }
    const factsAt = (bn: string) => factsAtEnd(bn);
    const report = (inst: Inst, cat: string, why: string) =>
      results.push({ file: path, fn, loc: locStr(inst.dbg), inst: inst.text.replace(/,\s*!.*$/, "").slice(0, 120), cat, why });

    const provenFor = (r: Root, facts: Fact[]) => {
      const provenUp: Lin[] = [], provenLo: Lin[] = [];
      const rel = facts.map((f) => {
        const x0 = resolve(f.a), y = resolve(f.b);
        const x = "err" in x0 ? null : sameRoot(x0.root, r) ? addLin(x0.off, f.aAdd) : null;
        const yy = "err" in y ? null : sameRoot(y.root, r) ? y.off : null;
        const plain = f.aAdd.c === 0 && f.aAdd.t.size === 0;
        return { f, x, y: yy, plain };
      });
      for (const { f, x, y, plain } of rel) {
        if (x && upperBoundOK(r, f.b)) provenUp.push(f.pred === "ult" ? addLin(x, lin(1)) : x);
        if (y && plain && lowerBoundOK(r, f.a)) provenLo.push(y);
      }
      const upTo = (u: Lin) => provenUp.some((p) => sameTerms(p, u) && p.c >= u.c);
      const loTo = (l: Lin) => provenLo.some((p) => sameTerms(p, l) && p.c <= l.c);
      for (const { f, x, y, plain } of rel) {
        if (x) {
          const u = resolve(f.b);
          if (!("err" in u) && sameRoot(u.root, r) && upTo(u.off)) provenUp.push(f.pred === "ult" ? addLin(x, lin(1)) : x);
        }
        if (y && plain) {
          const l = resolve(f.a);
          if (!("err" in l) && sameRoot(l.root, r) && loTo(l.off)) provenLo.push(y);
        }
      }
      return { upTo, loTo };
    };
    // Bounds provenance: a wide's ub/lb that were computed from another
    // pointer (sub-object narrowing such as &p->arr) must themselves lie
    // within that pointer's proven bounds, or the access check proves
    // nothing. Bounds from a raw pointer (counted_by parameter p+n) are the
    // ABI contract and are trusted; returns "trusted" for those.
    const boundsJustified = (slot: string, facts: Fact[], depth = 0): true | "trusted" | string => {
      if (depth > 6) return "provenance chain too deep";
      let trusted = false;
      for (const [k, isUp] of [[1, true], [2, false]] as [number, boolean][]) {
        const v = canonField(slot, k);
        if (v.includes("#")) { trusted = true; continue; }
        const x = resolve(v);
        if ("err" in x || x.root.kind === "unknown") return `bound ${v} unresolvable`;
        const r2 = x.root;
        if (r2.kind === "single") { trusted = true; continue; }
        if (r2.kind === "wide" && r2.slot === slot) continue;
        if (r2.kind === "obj" && x.off.t.size === 0 && r2.size !== null && (isUp ? x.off.c <= r2.size : x.off.c >= 0)) continue;
        const pf = provenFor(r2, facts);
        if (isUp ? pf.upTo(x.off) : pf.loTo(x.off)) {
          if (r2.kind === "wide") { const j = boundsJustified(r2.slot, facts, depth + 1); if (j === "trusted") trusted = true; else if (j !== true) return j; }
          continue;
        }
        return `${isUp ? "ub" : "lb"} ${v} = ${linStr(x.off)} from ${r2.kind} not proven within its parent`;
      }
      return trusted ? "trusted" : true;
    };
    const checkAccess = (b: Block, inst: Inst, addr: string, size: number | null, sizeAtom?: string, escape = false) => {
      const a = resolve(addr);
      if (escape) {
        // A wide-derived pointer leaving as a raw pointer (call argument or
        // store to a non-wide slot) is the callee's or later deref's only
        // evidence of validity; demand it points at >= 1 in-bounds byte.
        if ("err" in a || (a.root.kind !== "wide" && !(a.root.kind === "obj" && a.off.t.size))) return;
      }
      if ("err" in a) return report(inst, "UNKNOWN", a.err);
      const r = a.root;
      if (r.kind === "unknown") return report(inst, "UNKNOWN", r.why);
      const constOff = a.off.t.size === 0;
      if (r.kind === "obj" && constOff && size !== null) {
        if (r.size !== null && a.off.c >= 0 && a.off.c + size <= r.size) return report(inst, "CONST", `${r.name}[${a.off.c}..+${size}) <= ${r.size}`);
      }
      // a wide slot's own fields are objects; everything else needs a guard
      if (r.kind === "single" && constOff) return report(inst, "SINGLE", `${r.why} ${r.name} at const offset ${a.off.c} (type-bounded, not validated)`);
      const facts = factsAt(b.name);
      // access end = off + size (+ sizeAtom when the length is a variable)
      const end = addLin(a.off, size !== null ? lin(size) : lin(0, new Map([[atom(sizeAtom!), 1]])));
      // Pass 1: offsets of R proven <= the true upper bound / >= the true
      // lower bound. Pass 2 (one step of transitivity): a fact against an
      // intermediate bound R+c (a sub-object end like &s->arr[N]) counts when
      // R+c' <= ub was already proven with c' >= c (same variable terms).
      const { upTo, loTo } = provenFor(r, facts);
      // Static wide: ptr/ub/lb are all constant offsets from one object
      // (e.g. &local boxed as a wide), so the access is decided arithmetically.
      let staticUp = false, staticLo = false;
      if (r.kind === "wide" && a.off.t.size === 0 && size !== null) {
        const fld = (k: number) => { const n = canonField(r.slot, k); if (n.includes("#")) return null; const x = resolve(n); return "err" in x || x.off.t.size ? null : x; };
        const p0 = fld(0), p1 = fld(1), p2 = fld(2);
        if (p0 && p1 && sameRoot(p0.root, p1.root) && p0.off.c + a.off.c + size <= p1.off.c) staticUp = true;
        if (p0 && p2 && sameRoot(p0.root, p2.root) && p2.off.c <= p0.off.c + a.off.c) staticLo = true;
      }
      const upOK = upTo(end) || staticUp;
      // A wide whose ptr and lb are the same value needs no lower check at a
      // non-negative constant offset; the compiler elides it in that case.
      const loOK = loTo(a.off) || staticLo || (r.kind === "wide" && a.off.t.size === 0 && a.off.c >= 0 && canonField(r.slot, 0) === canonField(r.slot, 2) && !canonField(r.slot, 0).includes("#"));
      if (escape) return report(inst, upOK && loOK ? "ESC_CHECKED" : "ESC_UNCHECKED", `${r.kind} off=${linStr(a.off)} ${upOK ? "" : "no-upper "}${loOK ? "" : "no-lower"}`);
      if (upOK && loOK && r.kind === "wide") {
        const j = boundsJustified(r.slot, facts);
        if (j !== true && j !== "trusted") return report(inst, "FLAGGED", `checked against wide bounds that are not justified: ${j}`);
      }
      if (upOK && loOK) return report(inst, "CHECKED", `${r.kind} off=${linStr(a.off)}`);
      const miss = [!upOK && "upper", !loOK && "lower"].filter(Boolean).join("+");
      if (r.kind === "single") return report(inst, "FLAGGED", `variable offset ${linStr(a.off)} from ${r.why} ${r.name}, no ${miss} guard`);
      return report(inst, "FLAGGED", `${r.kind} root ${r.kind === "wide" ? r.load : (r as any).name}, off=${linStr(a.off)}, missing ${miss} guard`);
    };

    for (const b of blocks) for (const inst of b.insts) {
      let m;
      if (inst.op === "load" && (m = inst.text.match(/^%\S+ = load (?:volatile |atomic )?(.*)$/))) {
        const ops = splitTop(m[1].replace(/,\s*!.*$/, ""));
        let sz: number | null = null; try { sz = layout(ops[0]).size; } catch { }
        checkAccess(b, inst, stripTy(ops[1]), sz);
      } else if (inst.op === "store" && (m = inst.text.match(/^store (?:volatile |atomic )?(.*)$/))) {
        const ops = splitTop(m[1].replace(/,\s*!.*$/, ""));
        const toks = ops[0].split(/\s+/);
        let sz: number | null = null;
        for (let k = 1; k < toks.length && sz === null; k++) { try { sz = layout(toks.slice(0, k).join(" ")).size; } catch { } }
        checkAccess(b, inst, stripTy(ops[1]), sz);
        const val = stripTy(ops[0]);
        if (ops[0].startsWith("ptr ") && val.startsWith("%") && !wideFieldOf(stripTy(ops[1]))) checkAccess(b, inst, val, 1, undefined, true);
      } else if (inst.op === "call" && !/@llvm\.|@__safec_panic_at/.test(inst.text) && (m = inst.text.match(/@[\w.$"-]+\((.*)\)/))) {
        for (const o of splitTop(m[1])) if (o.startsWith("ptr ")) { const v = stripTy(o); if (v.startsWith("%")) checkAccess(b, inst, v, 1, undefined, true); }
      } else if (inst.op === "call" && (m = inst.text.match(/@llvm\.(memcpy|memmove|memset)[\w.]*\((.*)\)/))) {
        const ops = splitTop(m[2]);
        const lenV = parseValue(stripTy(ops[2]));
        const size = lenV.kind === "const" ? +lenV.s : null;
        const atomName = lenV.kind === "ssa" ? lenV.s : undefined;
        if (size === null && !atomName) { report(inst, "UNKNOWN", "mem* length " + ops[2]); continue; }
        checkAccess(b, inst, stripTy(ops[0]), size, atomName);
        if (m[1] !== "memset") checkAccess(b, inst, stripTy(ops[1]), size, atomName);
      } else if (inst.op === "call" && /@llvm\.(masked|vp)\./.test(inst.text)) {
        report(inst, "UNKNOWN", "vector memory intrinsic");
      }
    }
  }
}

for (const f of files) {
  try { analyzeFile(f); } catch (e: any) { if (VERBOSE) console.error(e.stack); results.push({ file: f, fn: "?", loc: "?", inst: "", cat: "UNKNOWN", why: "parse failure: " + e.message }); }
}
const counts: Record<string, number> = {};
for (const r of results) counts[r.cat] = (counts[r.cat] ?? 0) + 1;
if (JSONOUT) console.log(JSON.stringify({ counts, results: results.filter((r) => VERBOSE || r.cat === "FLAGGED" || r.cat === "UNKNOWN") }, null, 1));
else {
  for (const r of results) if (VERBOSE || r.cat === "FLAGGED" || r.cat === "UNKNOWN") console.log(`${r.cat}\t${r.loc}\t${r.fn}\t${r.why}\t| ${r.inst}`);
  console.log("COUNTS " + JSON.stringify(counts));
}
process.exit(counts.FLAGGED ? 1 : 0);
