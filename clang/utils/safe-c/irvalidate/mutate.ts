// mutate.ts: for each input .ll, for each conditional branch to a panic
// block, write a mutant whose branch falls through to the continue block
// (check deleted), run the validator, and count mutants it flags.
// Usage: bun mutate.ts out/*.ll
import { readFileSync, writeFileSync } from "fs";
import { spawnSync } from "child_process";
let total = 0, killed = 0, nullOnly = 0, escKilled = 0;
const survivors: string[] = [];
const byKind: Record<string, [number, number]> = {};
for (const f of process.argv.slice(2)) {
  const lines = readFileSync(f, "utf8").split("\n");
  const esc = (out: string) => +((out.match(/"ESC_UNCHECKED":(\d+)/) || [])[1] ?? 0);
  const base = esc(spawnSync("bun", ["validate.ts", f], { encoding: "utf8" }).stdout);
  lines.forEach((l, i) => {
    const m = l.match(/^(\s*)br i1 (%[\w.$-]+), label %([\w.$-]+), label %safec\.panic(.*)$/);
    if (!m) return;
    // classify the deleted check by its condition
    const def = lines.slice(Math.max(0, i - 400), i).reverse().find((x) => x.trimStart().startsWith(m[2] + " = ")) ?? "";
    const an = (l.match(/!annotation (![0-9]+)/) || [])[1];
    const anName = an ? ((lines.find((x) => x.startsWith(an + " = !{!\"")) || "").match(/"([^"]+)"/) || [])[1] : undefined;
    // ptr <= ptr+size is the wrap guard; the rule does not demand it
    const wrap = /icmp ule ptr (%[\w.$-]+), (%[\w.$-]+)/.exec(def);
    const kind = /icmp ne ptr .*, null/.test(def) ? "null" : wrap && lines.some((x) => x.includes(wrap[2] + " = getelementptr") && x.includes("ptr " + wrap[1] + ",")) ? "wrap" : (anName ?? "other");
    const mut = [...lines]; mut[i] = `${m[1]}br label %${m[3]}${m[4].replace(/, !prof.*$/, "")}`;
    const out = `mut/m.ll`;
    writeFileSync(out, mut.join("\n"));
    const r = spawnSync("bun", ["validate.ts", out], { encoding: "utf8" });
    const flagged = r.status === 1, escK = !flagged && esc(r.stdout) > base;
    if (escK) escKilled++;
    const k = flagged || escK;
    total++; if (k) killed++;
    byKind[kind] = byKind[kind] ?? [0, 0]; byKind[kind][0]++; if (k) byKind[kind][1]++;
    if (!k && kind !== "null" && kind !== "wrap") survivors.push(`${kind} ${f}:${i + 1}: ${def.trim().slice(0, 110)}`);
  });
}
console.log(JSON.stringify({ total, killed, escKilled, byKind }));
for (const s of survivors) console.log("SURVIVED " + s);
console.log("survivors(non-null): " + survivors.length);
