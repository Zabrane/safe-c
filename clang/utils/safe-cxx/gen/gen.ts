// API matrix fuzzer for Safe C++: writes one small program per (type, borrow, change, use, alias),
// per (type, edge-value API call) and per (type, iterator-taking algorithm, container mix-up).
// Usage: bun gen.ts [--out DIR] [--filter SUBSTR] [--aliases rotate|all|direct]
import { mkdirSync, mkdtempSync, writeFileSync } from "fs";
import { tmpdir } from "os";
import { join } from "path";

type K = "int" | "str" | "vint" | "char" | "pii" | "pis";
interface T {
  id: string;
  x: string; // declaration; NAME is replaced by the variable name
  y: string; // second object of the same type, smaller or different contents
  el?: K; // type of X[0] / *X.begin()
  mp?: K; // mapped type of a map
  deref?: K; // type of *X for optional / unique_ptr, alternative 1 for the variant
}

// Longer than libc++'s short-string buffer, and distinct, so a reallocation really frees memory.
const L1 = "the quick brown fox jumps over the lazy dog 0123456789 alpha beta gamma delta";
const L2 = "pack my box with five dozen liquor jugs 9876543210 epsilon zeta eta theta iota";
const LONG = "z".repeat(160);
const S = (s: string) => `std::string("${s}")`;
const IOTA = "1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16";

const TYPES: T[] = [
  { id: "vi", x: `std::vector<int> NAME = {${IOTA}};`, y: `std::vector<int> NAME = {101, 102, 103};`, el: "int" },
  { id: "vs", x: `std::vector<std::string> NAME = {${S(L1)}, ${S(L2)}, ${S(L1 + "1")}, ${S(L2 + "2")}};`, y: `std::vector<std::string> NAME = {${S(L2 + "y")}, ${S(L1 + "y")}};`, el: "str" },
  { id: "vvi", x: `std::vector<std::vector<int>> NAME = {{1, 2, 3, 4, 5, 6, 7, 8}, {9, 10, 11, 12, 13, 14, 15, 16}, {17, 18, 19, 20}};`, y: `std::vector<std::vector<int>> NAME = {{99, 98}};`, el: "vint" },
  { id: "str", x: `std::string NAME = "${L1}";`, y: `std::string NAME = "${L2}";`, el: "char" },
  { id: "dq", x: `std::deque<int> NAME(1100, 5);`, y: `std::deque<int> NAME(3, 6);`, el: "int" },
  { id: "ls", x: `std::list<int> NAME = {1, 2, 3, 4, 5, 6, 7, 8};`, y: `std::list<int> NAME = {50, 51};`, el: "int" },
  { id: "mii", x: `std::map<int, int> NAME = {{0, 10}, {1, 11}, {2, 12}, {3, 13}, {4, 14}, {5, 15}};`, y: `std::map<int, int> NAME = {{0, 90}, {7, 97}};`, el: "pii", mp: "int" },
  { id: "mis", x: `std::map<int, std::string> NAME = {{0, ${S(L1)}}, {1, ${S(L2)}}, {2, ${S(L1 + "2")}}, {3, ${S(L2 + "3")}}};`, y: `std::map<int, std::string> NAME = {{0, ${S(L2 + "y")}}, {7, ${S(L1 + "y")}}};`, el: "pis", mp: "str" },
  { id: "umii", x: `std::unordered_map<int, int> NAME = {{0, 10}, {1, 11}, {2, 12}, {3, 13}, {4, 14}, {5, 15}};`, y: `std::unordered_map<int, int> NAME = {{0, 90}, {7, 97}};`, el: "pii", mp: "int" },
  { id: "si", x: `std::set<int> NAME = {1, 2, 3, 4, 5, 6, 7, 8};`, y: `std::set<int> NAME = {50, 51};`, el: "int" },
  { id: "os", x: `std::optional<std::string> NAME = ${S(L1)};`, y: `std::optional<std::string> NAME = ${S(L2)};`, deref: "str" },
  { id: "ovi", x: `std::optional<std::vector<int>> NAME = std::vector<int>{${IOTA}};`, y: `std::optional<std::vector<int>> NAME = std::vector<int>{7, 8};`, deref: "vint" },
  { id: "var", x: `std::variant<int, std::string> NAME = ${S(L1)};`, y: `std::variant<int, std::string> NAME = 3;`, deref: "str" },
  { id: "up", x: `std::unique_ptr<std::vector<int>> NAME = std::make_unique<std::vector<int>>(std::vector<int>{${IOTA}});`, y: `std::unique_ptr<std::vector<int>> NAME = std::make_unique<std::vector<int>>(std::vector<int>{5, 6});`, deref: "vint" },
  { id: "ai", x: `std::array<int, 4> NAME = {1, 2, 3, 4};`, y: `std::array<int, 4> NAME = {5, 6, 7, 8};`, el: "int" },
  { id: "as", x: `std::array<std::string, 2> NAME = {${S(L1)}, ${S(L2)}};`, y: `std::array<std::string, 2> NAME = {${S(L2 + "y")}, ${S(L1 + "y")}};`, el: "str" },
];
// Edge family only: no borrow ops apply.
const BITSET: T = { id: "bs", x: `std::bitset<8> NAME;`, y: `std::bitset<8> NAME;` };

const RA = ["vi", "vs", "vvi", "str", "dq", "ai", "as"];
const FB = [...RA, "ls"];
const MAPS = ["mii", "mis", "umii"];
const ITER = [...FB, ...MAPS, "si"];
const OPT = ["os", "ovi"];
const SEQ = ["vi", "vs", "vvi", "str", "dq", "ls"];
const NOSTR = ["vi", "vs", "vvi", "dq", "ls"];
const ALL = TYPES.map((t) => t.id);
const inList = (l: string[]) => (t: T) => l.includes(t.id);

const VAL: Record<K, string> = { int: "7", str: S(LONG), vint: "std::vector<int>{9, 9, 9}", char: "'z'", pii: "7", pis: "7" };
const elOf = (t: T): K => (t.el ?? t.deref ?? "int") as K;
const subst = (s: string, t: T, X: string): string =>
  s.replaceAll("$X", X).replaceAll("$Y", "Y").replaceAll("$V", VAL[elOf(t)]).replaceAll("$MV", VAL[t.mp ?? "int"]).replaceAll("$S", `"${LONG}"`);

// ---------- uses, by the kind of the borrow r ----------
const P = (f: string, a: string) => `std::printf("${f}\\n", ${a});`;
const USES: Record<string, string[]> = {
  int: [P("%d", "r"), `r = 3; ${P("%d", "r")}`, `int c = r + 1; ${P("%d", "c")}`],
  char: [P("%d", "(int)r"), `char c = r; ${P("%c", "c")}`],
  str: [P("%zu", "r.size()"), P("%c", "r[0]"), P("%d", '(int)(r == "abc")'), `std::string c(r); ${P("%zu", "c.size()")}`],
  vint: [P("%zu", "r.size()"), P("%d", "r[0]"), `int s = 0; for (int v : r) s += v; ${P("%d", "s")}`],
  "it:int": [P("%d", "*r"), `int c = *r + 1; ${P("%d", "c")}`],
  "it:char": [P("%d", "(int)*r")],
  "it:str": [P("%zu", "r->size()"), P("%c", "(*r)[0]")],
  "it:vint": [P("%zu", "r->size()"), P("%d", "(*r)[0]")],
  "it:pii": [P("%d", "r->first"), P("%d", "r->second")],
  "it:pis": [P("%d", "r->first"), P("%zu", "r->second.size()"), P("%c", "r->second[0]")],
  sv: [P("%zu", "r.size()"), P("%c", "r[0]"), P("%d", '(int)(r == "abc")'), `std::string c(r); ${P("%zu", "c.size()")}`, P("%zu", "r.substr(1).size()")],
  "span:int": [P("%zu", "r.size()"), P("%d", "r[0]"), P("%d", "r.front()")],
  "span:str": [P("%zu", "r.size()"), P("%zu", "r[0].size()")],
  "span:vint": [P("%zu", "r.size()"), P("%d", "r[0][0]")],
  cptr: [P("%c", "r[0]"), P("%zu", "std::strlen(r)"), `std::string c(r); ${P("%zu", "c.size()")}`, P("%d", 'std::strcmp(r, "abc")')],
  iptr: [P("%d", "r[0]"), P("%d", "*r")],
  viewint: [`int s = 0; for (auto e : r) s += e; ${P("%d", "s")}`],
  ptrvint: [P("%zu", "r->size()"), P("%d", "(*r)[0]")],
  "sb:pii": [`${P("%d", "a")} ${P("%d", "b")}`],
  "sb:pis": [`${P("%d", "a")} ${P("%zu", "b.size()")}`],
};
const itKind = (k: K) => `it:${k}`;

interface Borrow { id: string; tpl: string; fits: (t: T) => boolean; kind: (t: T) => string }
const B = (id: string, tpl: string, fits: (t: T) => boolean, kind: (t: T) => string): Borrow => ({ id, tpl, fits, kind });
const elk = (t: T) => elOf(t);
const BORROWS: Borrow[] = [
  B("idx0", "auto& r = $X[0];", inList([...RA, ...MAPS]), (t) => t.mp ?? elOf(t)),
  B("front", "auto& r = $X.front();", inList(FB), elk),
  B("back", "auto& r = $X.back();", inList(FB), elk),
  B("begin", "auto r = $X.begin();", inList(ITER), (t) => itKind(t.el!)),
  B("begin1", "auto r = $X.begin() + 1;", inList(RA), (t) => itKind(t.el!)),
  B("endm1", "auto r = $X.end() - 1;", inList(RA), (t) => itKind(t.el!)),
  B("derefbegin", "auto& r = *$X.begin();", inList([...FB, "si"]), elk),
  B("derefrbegin", "auto& r = *$X.rbegin();", inList([...FB, "si"]), elk),
  B("at0", "auto& r = $X.at(0);", inList(RA), elk),
  B("at1", "auto& r = $X.at(1);", inList(MAPS), (t) => t.mp!),
  B("idx1", "auto& r = $X[1];", inList(MAPS), (t) => t.mp!),
  B("idx00", "auto& r = $X[0][0];", inList(["vvi", "vs", "as"]), (t) => (t.id == "vvi" ? "int" : "char")),
  B("svfull", "std::string_view r = $X;", inList(["str"]), () => "sv"),
  B("svsub", "std::string_view r = $X.substr(1);", inList(["str"]), () => "sv"),
  B("svdata", "std::string_view r($X.data(), 4);", inList(["str"]), () => "sv"),
  B("svelem", "std::string_view r = $X[0];", inList(["vs", "as"]), () => "sv"),
  B("cstr", "const char* r = $X.c_str();", inList(["str"]), () => "cptr"),
  B("cdata", "const char* r = $X.data();", inList(["str"]), () => "cptr"),
  B("span", "std::span<int> r($X);", inList(["vi", "ai"]), () => "span:int"),
  B("spans", "std::span<std::string> r($X);", inList(["vs", "as"]), () => "span:str"),
  B("spanv", "std::span<std::vector<int>> r($X);", inList(["vvi"]), () => "span:vint"),
  B("subspan", "auto r = std::span<int>($X).subspan(1);", inList(["vi", "ai"]), () => "span:int"),
  B("dataptr", "int* r = $X.data();", inList(["vi", "ai"]), () => "iptr"),
  B("addrelem", "int* r = &$X[0];", inList(["vi", "ai"]), () => "iptr"),
  B("derefopt", "auto& r = *$X;", inList([...OPT, "up"]), (t) => t.deref!),
  B("value", "auto& r = $X.value();", inList(OPT), (t) => t.deref!),
  B("get1", "auto& r = std::get<1>($X);", inList(["var"]), () => "str"),
  B("gettype", "auto& r = std::get<std::string>($X);", inList(["var"]), () => "str"),
  B("getif", "auto* r = std::get_if<1>(&$X);", inList(["var"]), () => "ptrstr"),
  B("upget", "auto* r = $X.get();", inList(["up"]), () => "ptrvint"),
  B("sbmap", "auto& [a, b] = *$X.begin();", inList(MAPS), (t) => `sb:${t.el}`),
  B("rfind", "auto r = std::ranges::find($X, 3);", inList(["vi", "dq", "ls", "ai"]), () => "it:int"),
  B("memfind", "auto r = $X.find(3);", inList(["si"]), () => "it:int"),
  B("mapfind", "auto r = $X.find(1);", inList(MAPS), (t) => itKind(t.el!)),
  B("viewall", "auto r = std::views::all($X);", inList(["vi", "dq", "ls", "ai"]), () => "viewint"),
];
USES.ptrstr = USES["it:str"];

// ---------- change ops ----------
interface Change { id: string; tpl: string; fits: (t: T) => boolean }
const C = (id: string, tpl: string, fits: (t: T) => boolean): Change => ({ id, tpl, fits });
const GROW = [...SEQ, ...MAPS, "si"];
const CHANGES: Change[] = [
  C("copy", "$X = $Y;", (t) => t.id != "up"),
  C("move", "$X = std::move($Y);", inList(ALL)),
  C("emptybraces", "$X = {};", (t) => !["var", "up"].includes(t.id)),
  C("nullptr", "$X = nullptr;", inList(["up"])),
  C("stdswap", "std::swap($X, $Y);", inList(ALL)),
  C("memswap", "$X.swap($Y);", inList(ALL)),
  C("push_back", "$X.push_back($V);", inList(SEQ)),
  C("emplace_back", "$X.emplace_back($V);", inList(NOSTR)),
  C("insert_begin", "$X.insert($X.begin(), $V);", inList(SEQ)),
  C("insert_end", "$X.insert($X.end(), $V);", inList(SEQ)),
  C("emplace_pos", "$X.emplace($X.begin(), $V);", inList(NOSTR)),
  C("erase_first", "$X.erase($X.begin());", inList(SEQ)),
  C("erase_all", "$X.erase($X.begin(), $X.end());", inList(SEQ)),
  C("clear", "$X.clear();", inList(GROW)),
  C("resize", "$X.resize(1000);", inList(SEQ)),
  C("reserve", "$X.reserve(10000);", inList(["vi", "vs", "vvi", "str"])),
  C("shrink", "$X.shrink_to_fit();", inList(["vi", "vs", "vvi", "str", "dq"])),
  C("assign_n", "$X.assign(3, $V);", inList(SEQ)),
  C("pop_back", "$X.pop_back();", inList(SEQ)),
  C("pop_front", "$X.pop_front();", inList(["dq", "ls"])),
  C("push_front", "$X.push_front($V);", inList(["dq", "ls"])),
  C("elem_assign", "$X[0] = $V;", inList(RA)),
  C("front_assign", "$X.front() = $V;", inList(FB)),
  C("std_sort", "std::sort($X.begin(), $X.end());", inList(RA)),
  C("std_reverse", "std::reverse($X.begin(), $X.end());", inList(FB)),
  C("std_fill", "std::fill($X.begin(), $X.end(), $V);", inList(FB)),
  C("arr_fill", "$X.fill($V);", inList(["ai", "as"])),
  C("list_sort", "$X.sort();", inList(["ls"])),
  C("list_unique", "$X.unique();", inList(["ls"])),
  C("list_splice", "$X.splice($X.begin(), $Y);", inList(["ls"])),
  C("str_pluseq", `$X += $S;`, inList(["str"])),
  C("str_append", `$X.append($S);`, inList(["str"])),
  C("str_replace", `$X.replace(0, 2, $S);`, inList(["str"])),
  C("str_assign_lit", `$X = $S;`, inList(["str"])),
  C("str_assign", `$X.assign($S);`, inList(["str"])),
  C("str_insert", `$X.insert(0, $S);`, inList(["str"])),
  C("str_erase_pos", `$X.erase(0);`, inList(["str"])),
  C("str_erase_pn", `$X.erase(0, 3);`, inList(["str"])),
  C("str_append_n", `$X.append(1000, 'c');`, inList(["str"])),
  C("str_selfappend", `$X += $X;`, inList(["str"])),
  C("map_new", "$X[99] = $MV;", inList(MAPS)),
  C("map_old", "$X[1] = $MV;", inList(MAPS)),
  C("map_erase_key", "$X.erase(1);", inList([...MAPS, "si"])),
  C("map_erase_it", "$X.erase($X.begin());", inList([...MAPS, "si"])),
  C("map_insert", "$X.insert({77, $MV});", inList(MAPS)),
  C("map_emplace", "$X.emplace(55, $MV);", inList(MAPS)),
  C("map_ioa", "$X.insert_or_assign(1, $MV);", inList(MAPS)),
  C("map_merge", "$X.merge($Y);", inList([...MAPS, "si"])),
  C("map_extract", "$X.extract(1);", inList([...MAPS, "si"])),
  C("map_grow", "for (int i = 100; i < 400; ++i) $X[i] = $MV;", inList(MAPS)),
  C("umap_rehash", "$X.rehash(1000);", inList(["umii"])),
  C("umap_reserve", "$X.reserve(5000);", inList(["umii"])),
  C("set_insert", "$X.insert(99);", inList(["si"])),
  C("set_emplace", "$X.emplace(55);", inList(["si"])),
  C("set_grow", "for (int i = 100; i < 400; ++i) $X.insert(i);", inList(["si"])),
  C("opt_reset", "$X.reset();", inList([...OPT, "up"])),
  C("opt_emplace", "$X.emplace($V);", inList(OPT)),
  C("opt_assign", "$X = $V;", inList(OPT)),
  C("opt_nullopt", "$X = std::nullopt;", inList(OPT)),
  C("opt_deref_assign", "*$X = $V;", inList(OPT)),
  C("opt_value_assign", "$X.value() = $V;", inList(OPT)),
  C("var_int", "$X = 5;", inList(["var"])),
  C("var_emplace0", "$X.emplace<0>(5);", inList(["var"])),
  C("var_str", `$X = std::string("${LONG}");`, inList(["var"])),
  C("var_emplace1", `$X.emplace<1>("${LONG}");`, inList(["var"])),
  C("var_get_assign", `std::get<1>($X) = std::string("${LONG}");`, inList(["var"])),
  C("up_make", "$X = std::make_unique<std::vector<int>>(2, 2);", inList(["up"])),
  C("up_push", "$X->push_back(1);", inList(["up"])),
  C("up_clear", "$X->clear();", inList(["up"])),
  C("up_shrink", "$X->shrink_to_fit();", inList(["up"])),
  C("up_resize", "$X->resize(1000);", inList(["up"])),
  C("up_deref_empty", "*$X = {};", inList(["up"])),
  C("up_deref_copy", "*$X = *Y;", inList(["up"])),
  C("h_ref", "h_ref($X);", inList(ALL)),
  C("h_clear", "h_clear($X);", inList(GROW)),
  C("h_span", "h_span(std::span($X));", inList(["vi", "vs", "vvi", "str", "ai", "as"])),
  C("h_iter", "h_iter($X.begin(), $X.end());", inList(FB)),
  C("h_push", "h_push($X, $V);", inList(SEQ)),
];

const ALIASES = ["direct", "ref", "fn", "lambda"] as const;
type Alias = (typeof ALIASES)[number];

// ---------- edge values ----------
const EDGE: [string, string][] = [
  ["zero", "size_t n = 0;"],
  ["szm1", "size_t n = X.size() - 1;"],
  ["sz", "size_t n = X.size();"],
  ["szp1", "size_t n = X.size() + 1;"],
  ["npos", "size_t n = std::string::npos;"],
  ["minus1u", "size_t n = (size_t)-1;"],
  ["shl40", "size_t n = (size_t)1 << 40;"],
  ["minus1i", "int n = -1;"],
];
interface Edge { id: string; tpl: string; fits: string[] }
const PR = (e: string) => P("%zu", `(size_t)(${e})`);
const E = (id: string, tpl: string, fits: string[]): Edge => ({ id, tpl, fits });
const SV = ["str", "vi", "vs", "dq"]; // sequences with random-access iterators and erase/insert
const EDGES: Edge[] = [
  E("substr_n", `std::string s = X.substr(n); ${PR("s.size()")}`, ["str"]),
  E("substr_2n", `std::string s = X.substr(2, n); ${PR("s.size()")}`, ["str"]),
  E("substr_n2", `std::string s = X.substr(n, 2); ${PR("s.size()")}`, ["str"]),
  E("erase_n2", `X.erase(n, 2); ${PR("X.size()")}`, ["str"]),
  E("erase_2n", `X.erase(2, n); ${PR("X.size()")}`, ["str"]),
  E("insert_str", `X.insert(n, "abc"); ${PR("X.size()")}`, ["str"]),
  E("insert_cn", `X.insert(1, "abc", n); ${PR("X.size()")}`, ["str"]),
  E("replace_n", `X.replace(n, 2, "xy"); ${PR("X.size()")}`, ["str"]),
  E("replace_len_n", `X.replace(2, n, "xy"); ${PR("X.size()")}`, ["str"]),
  E("replace_cnt", `X.replace(1, 1, "xy", n); ${PR("X.size()")}`, ["str"]),
  E("append_cn", `X.append("abc", n); ${PR("X.size()")}`, ["str"]),
  E("compare_n", `int c = X.compare(n, 2, "ab"); ${P("%d", "c")}`, ["str"]),
  E("compare_len_n", `int c = X.compare(1, n, "ab"); ${P("%d", "c")}`, ["str"]),
  E("find_s", `size_t f = X.find("a", n); ${PR("f")}`, ["str"]),
  E("find_first_of", `size_t f = X.find_first_of("ab", n); ${PR("f")}`, ["str"]),
  E("resize_c", `X.resize(n, 'c'); ${PR("X.size()")}`, ["str"]),
  E("fill_ctor", `std::string s2(n, 'c'); ${PR("s2.size()")}`, ["str"]),
  E("subctor_n", `std::string s2(X, 1, n); ${PR("s2.size()")}`, ["str"]),
  E("cstr_ctor", `std::string s2("abc", n); ${PR("s2.size()")}`, ["str"]),
  E("copy_pos", `char buf[8]; size_t c = X.copy(buf, 4, n); ${PR("c")}`, ["str"]),
  E("copy_cnt", `char buf[8]; size_t c = X.copy(buf, n, 0); ${PR("c")}`, ["str"]),
  E("sv_substr", `std::string_view v(X); ${PR("v.substr(n).size()")}`, ["str"]),
  E("sv_prefix", `std::string_view v(X); v.remove_prefix(n); ${PR("v.size()")}`, ["str"]),
  E("sv_ptrlen", `std::string_view v(X.data(), n); ${PR("v.size()")}`, ["str"]),
  E("sv_copy", `std::string_view v(X); char buf[8]; size_t c = v.copy(buf, n, 0); ${PR("c")}`, ["str"]),
  E("iter_plus", `${P("%d", "(int)*(X.begin() + n)")}`, ["str", "vi", "dq"]),
  E("erase_it", `X.erase(X.begin() + n); ${PR("X.size()")}`, SV),
  E("erase_range_n", `X.erase(X.begin(), X.begin() + n); ${PR("X.size()")}`, SV),
  E("erase_range_end", `X.erase(X.begin() + n, X.end()); ${PR("X.size()")}`, SV),
  E("erase_range_1n", `X.erase(X.begin() + 1, X.begin() + n); ${PR("X.size()")}`, SV),
  E("insert_it", `X.insert(X.begin() + n, $V); ${PR("X.size()")}`, SV),
  E("insert_cnt", `X.insert(X.begin(), n, $V); ${PR("X.size()")}`, ["vi", "vs"]),
  E("resize_n", `X.resize(n); ${PR("X.size()")}`, SV),
  E("reserve_n", `X.reserve(n); ${PR("X.size()")}`, ["str", "vi"]),
  E("assign_n", `X.assign(n, $V); ${PR("X.size()")}`, ["vi", "dq"]),
  E("ctor_n", `decltype(X) z(n); ${PR("z.size()")}`, ["vi"]),
  E("ctor_nv", `decltype(X) z(n, $V); ${PR("z.size()")}`, ["vi"]),
  E("at", `auto& e = X.at(n); ${PR("&e != nullptr")}`, ["str", "vi", "vs", "dq", "ai", "as"]),
  E("index_val", `${P("%d", "(int)X[n]")}`, ["str", "vi", "dq", "ai"]),
  E("index_len", `${PR("X[n].size()")}`, ["vs", "as"]),
  E("index_write", `X[n] = $V;`, ["vi", "vs", "ai"]),
  E("subspan", `auto sp = std::span(X).subspan(n); ${PR("sp.size()")}`, ["vi", "ai"]),
  E("subspan_1n", `auto sp = std::span(X).subspan(1, n); ${PR("sp.size()")}`, ["vi", "ai"]),
  E("span_first", `auto sp = std::span(X).first(n); ${PR("sp.size()")}`, ["vi", "ai"]),
  E("span_last", `auto sp = std::span(X).last(n); ${PR("sp.size()")}`, ["vi", "ai"]),
  E("span_ptrlen", `std::span<int> sp(X.data(), n); ${PR("sp.size()")} ${P("%d", "sp[0]")}`, ["vi", "ai"]),
  E("span_index", `std::span<int> sp(X); ${P("%d", "sp[n]")}`, ["vi", "ai"]),
  E("copy_n_self", `std::copy_n(X.begin(), n, X.begin()); ${PR("X.size()")}`, ["vi", "ai"]),
  E("copy_n_other", `std::copy_n(X.begin(), n, Y.begin()); ${PR("Y.size()")}`, ["vi", "ai"]),
  E("fill_n", `std::fill_n(X.begin(), n, $V); ${PR("X.size()")}`, ["vi", "ai", "vs"]),
  E("self_insert_range", `X.insert(X.begin() + 1, X.begin(), X.begin() + n); ${PR("X.size()")}`, ["vi", "dq"]),
  E("bs_test", `${P("%d", "(int)X.test(n)")}`, ["bs"]),
  E("bs_set", `X.set(n); ${PR("X.count()")}`, ["bs"]),
  E("bs_reset", `X.reset(n); ${PR("X.count()")}`, ["bs"]),
  E("bs_flip", `X.flip(n); ${PR("X.count()")}`, ["bs"]),
  E("bs_index", `${P("%d", "(int)X[n]")}`, ["bs"]),
  E("bs_shift", `auto z = X << n; ${PR("z.count()")}`, ["bs"]),
];

// ---------- container mix-ups ----------
// {a} {b} {c} {d} each name X or Y; every assignment of names to slots is generated.
interface Mix { id: string; tpl: string; slots: string[]; needsV?: boolean; ra?: boolean }
const MIXES: Mix[] = [
  { id: "insert_pos", tpl: "X.insert({a}.begin(), $V);", slots: ["a"], needsV: true },
  { id: "insert_pos_end", tpl: "X.insert({a}.end(), $V);", slots: ["a"], needsV: true },
  { id: "erase_it", tpl: "X.erase({a}.begin());", slots: ["a"] },
  { id: "erase_it_last", tpl: "X.erase({a}.end() - 1);", slots: ["a"], ra: true },
  { id: "erase_range", tpl: "X.erase({a}.begin(), {b}.end());", slots: ["a", "b"] },
  { id: "assign_range", tpl: "X.assign({a}.begin(), {b}.end());", slots: ["a", "b"] },
  { id: "insert_range", tpl: "X.insert({a}.begin(), {b}.begin(), {c}.end());", slots: ["a", "b", "c"] },
  { id: "copy", tpl: "std::copy({a}.begin(), {b}.end(), {c}.begin());", slots: ["a", "b", "c"] },
  { id: "copy_backward", tpl: "std::copy_backward({a}.begin(), {b}.end(), {c}.end());", slots: ["a", "b", "c"], ra: true },
  { id: "sort", tpl: "std::sort({a}.begin(), {b}.end());", slots: ["a", "b"], ra: true },
  { id: "reverse", tpl: "std::reverse({a}.begin(), {b}.end());", slots: ["a", "b"] },
  { id: "fill", tpl: "std::fill({a}.begin(), {b}.end(), $V);", slots: ["a", "b"], needsV: true },
  { id: "find", tpl: "auto f = std::find({a}.begin(), {b}.end(), $V); (void)f;", slots: ["a", "b"], needsV: true },
  { id: "rotate", tpl: "std::rotate({a}.begin(), std::next({b}.begin()), {c}.end());", slots: ["a", "b", "c"] },
  { id: "rotate_copy", tpl: "std::rotate_copy({a}.begin(), std::next({b}.begin()), {c}.end(), {d}.begin());", slots: ["a", "b", "c", "d"] },
  { id: "merge", tpl: "std::merge({a}.begin(), {a}.end(), {b}.begin(), {b}.end(), {c}.begin());", slots: ["a", "b", "c"], ra: true },
  { id: "equal3", tpl: "bool q = std::equal({a}.begin(), {a}.end(), {b}.begin()); " + P("%d", "(int)q"), slots: ["a", "b"] },
  { id: "equal4", tpl: "bool q = std::equal({a}.begin(), {b}.end(), {c}.begin(), {d}.end()); " + P("%d", "(int)q"), slots: ["a", "b", "c", "d"] },
  { id: "swap_ranges", tpl: "std::swap_ranges({a}.begin(), {a}.end(), {b}.begin());", slots: ["a", "b"] },
  { id: "count", tpl: "auto k = std::count({a}.begin(), {b}.end(), $V); " + P("%zu", "(size_t)k"), slots: ["a", "b"], needsV: true },
  { id: "move_range", tpl: "std::move({a}.begin(), {b}.end(), {c}.begin());", slots: ["a", "b", "c"] },
];
const MIXTYPES = [...FB, ...MAPS, "si"];

// ---------- emission ----------
const HDRS: [RegExp, string][] = [
  [/std::vector/, "vector"], [/std::string_view/, "string_view"], [/std::string/, "string"], [/std::deque/, "deque"],
  [/std::list/, "list"], [/std::unordered_map/, "unordered_map"], [/std::map/, "map"], [/std::set/, "set"],
  [/std::optional|std::nullopt/, "optional"], [/std::variant|std::get/, "variant"], [/std::unique_ptr|make_unique/, "memory"],
  [/std::array/, "array"], [/std::span/, "span"], [/std::bitset/, "bitset"], [/std::ranges|std::views/, "ranges"],
  [/std::(sort|reverse|fill|copy|rotate|merge|equal|find|count|swap_ranges|move\(|fill_n|copy_n)/, "algorithm"],
  [/std::next/, "iterator"], [/std::(strlen|strcmp)/, "cstring"], [/std::(swap|move|pair)/, "utility"],
];
const HELPERS = `template <class C> C& id(C& c) { return c; }
template <class C> void h_ref(C& c) { c = C(); }
template <class C> void h_clear(C& c) { c.clear(); }
template <class T> void h_span(std::span<T> s) { for (auto& e : s) { auto t = std::move(e); } }
template <class It> void h_iter(It f, It l) { for (; f != l; ++f) { auto t = std::move(*f); } }
template <class C, class V> void h_push(C& c, V v) { c.push_back(v); }
`;
function program(idea: string, decls: string, body: string): string {
  const main = `int main() {\n${decls}\n${body}\n  return 0;\n}\n`;
  const usesHelpers = /\bh_\w+\(|\bid\(/.test(main);
  const hs = new Set<string>(["cstdio"]);
  const text = main + (usesHelpers ? HELPERS : "");
  if (usesHelpers) ["span", "utility"].forEach((h) => hs.add(h));
  for (const [re, h] of HDRS) if (re.test(text)) hs.add(h);
  const inc = [...hs].map((h) => `#include <${h}>`).join("\n");
  return `// ${idea}\n${inc}\n${usesHelpers ? HELPERS : ""}${main}`;
}
const decl = (t: T, name: string, second = false) => `  ${(second ? t.y : t.x).replace("NAME", name)}`;
const decls = (t: T) => `${decl(t, "X")}\n${decl(t, "Y", true)}`;

function main() {
  const args = process.argv.slice(2);
  const opt = (n: string) => { const i = args.indexOf(n); return i >= 0 ? args[i + 1] : undefined; };
  const outDir = opt("--out") ?? mkdtempSync(join(tmpdir(), "safecxx-gen."));
  const filter = opt("--filter") ?? "";
  const aliasMode = opt("--aliases") ?? "rotate";
  mkdirSync(outDir, { recursive: true });
  const counts: Record<string, number> = { main: 0, edge: 0, mix: 0 };
  const emit = (fam: string, name: string, src: string) => {
    if (!name.includes(filter)) return;
    writeFileSync(join(outDir, `${name}.cpp`), src);
    counts[fam]++;
  };

  // Families 2+3+4+5: borrow, change (through an alias), use.
  for (const t of TYPES) {
    let ci = 0;
    for (const b of BORROWS) {
      if (!b.fits(t)) continue;
      const kind = b.kind(t);
      const uses = USES[kind];
      if (!uses) throw new Error(`no uses for ${kind} (${b.id} on ${t.id})`);
      for (const c of CHANGES) {
        if (!c.fits(t)) continue;
        ci++;
        // "rotate" (default): one alias per combination, half of them direct, so every alias is covered at a quarter of the cost of "all".
        const cycle: Alias[] = ["direct", "ref", "direct", "fn", "direct", "lambda"];
        const aliases: Alias[] = aliasMode == "all" ? [...ALIASES] : aliasMode == "direct" ? ["direct"] : [cycle[ci % cycle.length]];
        aliases.forEach((al, ai) => {
          const u = (ci + ai) % uses.length;
          const chg = subst(c.tpl, t, al == "ref" ? "A" : al == "fn" ? "id(X)" : al == "lambda" ? "c" : "X");
          // The lambda takes X by reference as a parameter: Safe C++ rejects non-const reference captures.
          const stmt = al == "lambda" ? `[](auto& c, auto& Y) { ${chg} }(X, Y);` : chg;
          const body = `  ${al == "ref" ? "auto& A = X;\n  " : ""}${subst(b.tpl, t, "X")}\n  ${stmt}\n  ${uses[u]}`;
          emit("main", `main_${t.id}_${b.id}_${c.id}_${al}_u${u}`,
            program(`type=${t.id} borrow=${b.id} change=${c.id} alias=${al} use=${u}`, decls(t), body));
        });
      }
    }
  }

  // Family 6: edge values.
  for (const t of [...TYPES, BITSET]) {
    for (const e of EDGES) {
      if (!e.fits.includes(t.id)) continue;
      for (const [vid, vdef] of EDGE) {
        emit("edge", `edge_${t.id}_${e.id}_${vid}`,
          program(`edge type=${t.id} op=${e.id} n=${vid}`, decls(t), `  ${vdef}\n  ${subst(e.tpl, t, "X")}`));
      }
    }
  }

  // Family 7: container mix-ups.
  for (const t of TYPES.filter((t) => MIXTYPES.includes(t.id))) {
    for (const m of MIXES) {
      if (m.needsV && (t.mp || t.id == "si")) continue; // no plain element value for these
      if (m.ra && !RA.includes(t.id)) continue;
      const k = m.slots.length;
      const combos: string[][] = [];
      if (k <= 3) for (let i = 0; i < 1 << k; i++) combos.push(m.slots.map((_, j) => ((i >> j) & 1 ? "Y" : "X")));
      else {
        combos.push(m.slots.map(() => "X"), m.slots.map(() => "Y"));
        for (let j = 0; j < k; j++) combos.push(m.slots.map((_, i) => (i == j ? "Y" : "X")));
      }
      for (const combo of combos) {
        let s = m.tpl;
        m.slots.forEach((sl, i) => (s = s.replaceAll(`{${sl}}`, combo[i])));
        emit("mix", `mix_${t.id}_${m.id}_${combo.join("")}`,
          program(`mix type=${t.id} op=${m.id} containers=${combo.join("")}`, decls(t),
            `  ${subst(s, t, "X")}\n  ${P("%zu", "(size_t)X.size()")} ${P("%zu", "(size_t)Y.size()")}`));
      }
    }
  }
  console.log(`out=${outDir}`);
  for (const [k, v] of Object.entries(counts)) console.log(`family ${k}: ${v}`);
}
main();
