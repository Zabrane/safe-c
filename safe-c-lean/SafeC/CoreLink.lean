-- Files agree (rules.md section 6): each file is checked against its own declarations of the
-- functions it calls; when those agree with the definitions (the link check, and `fn-promise` for a
-- function pointer's type), the separately checked files are a checked program, and `core_sound` holds.
import SafeC.CoreCall
namespace SafeC.Core

/-- What a declaration says about a function: its parameter kinds and its result. -/
structure Sig where
  params : List PK
  rt : RT
  deriving DecidableEq

def Fn.sig (fn : Fn) : Sig := ⟨fn.params, fn.rt⟩

/-- A file's view of the program: each function as that file declares it (no body). -/
def declP (ds : List Sig) : Prog := ds.map fun d => ⟨d.params, d.rt, 0, .skip⟩

/-- A file: its declaration of every function, and the functions it defines. -/
structure File where
  decls : List Sig
  defs : List Nat

/-- Each file passes the checker on its own, against its own declarations. -/
def File.ok (R : Rules) (P : Prog) (F : File) : Bool :=
  F.defs.all fun i => match P[i]? with | some fn => chkFn R (declP F.decls) fn | none => false

/-- The link check: every file declares every function as it is defined. -/
def File.agrees (P : Prog) (F : File) : Bool := F.decls == P.map Fn.sig

theorem declP_sig (ds : List Sig) : (declP ds).map Fn.sig = ds := by
  induction ds <;> simp_all [declP, Fn.sig]

theorem callK_sigs {R : Rules} {P Q : Prog} (h : P.map Fn.sig = Q.map Fn.sig) (np d m f args g) :
    callK R P np d m f args g = callK R Q np d m f args g := by
  have e : (P[f]?).map Fn.sig = (Q[f]?).map Fn.sig := by
    rw [← List.getElem?_map, ← List.getElem?_map, h]
  unfold callK
  cases hp : P[f]? with
  | none => cases hq : Q[f]? with
    | none => rfl
    | some fn' => rw [hp, hq] at e; cases e
  | some fn => cases hq : Q[f]? with
    | none => rw [hp, hq] at e; cases e
    | some fn' =>
      rw [hp, hq] at e; simp [Fn.sig] at e
      simp only [e.1, e.2]

/-- The checker reads only the signatures of the other functions, never their bodies. -/
theorem chk_sigs {R : Rules} {P Q : Prog} (h : P.map Fn.sig = Q.map Fn.sig) (fn : Fn) :
    ∀ (c : Cmd) (g : St), chk R P fn c g = chk R Q fn c g := by
  intro c
  induction c with
  | seq c d ihc ihd => intro g; simp only [chk, ihc, ihd]
  | ite b c d ihc ihd => intro g; simp only [chk, ihc, ihd]
  | «while» b c ih => intro g; simp only [chk, ih]
  | call d m f args => intro g; simp only [chk, callK_sigs h]
  | _ => intro g; rfl

theorem chkFn_sigs {R : Rules} {P Q : Prog} (h : P.map Fn.sig = Q.map Fn.sig) (fn : Fn) :
    chkFn R P fn = chkFn R Q fn := by
  simp only [chkFn, chk_sigs h]

/-- **Separate checking is whole-program checking once the files agree.** If
every function is defined in some file, each file passes the checker against
its own declarations, and every file's declarations are the definitions'
(the link check), the program passes the checker. -/
theorem link_ok (R : Rules) (P : Prog) (files : List File)
    (hcover : ∀ i, i < P.length → ∃ F ∈ files, i ∈ F.defs)
    (hsep : ∀ F ∈ files, F.ok R P = true) (hlink : ∀ F ∈ files, F.agrees P = true) :
    checkProg R P = true := by
  unfold checkProg
  rw [List.all_eq_true]
  intro fn hfn
  obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem hfn
  obtain ⟨F, hF, hd⟩ := hcover i hi
  have hs := hsep F hF
  have hl : F.decls = P.map Fn.sig := by simpa [File.agrees] using hlink F hF
  unfold File.ok at hs
  rw [List.all_eq_true] at hs
  have := hs i hd
  rw [List.getElem?_eq_getElem hi] at this
  simp only at this
  rw [chkFn_sigs (Q := P) (by rw [declP_sig, hl])] at this
  exact this

/-- With the link check, separately checked files never reach a memory error. -/
theorem link_sound (movedOnTrue : Bool) (P : Prog) (files : List File)
    (hcover : ∀ i, i < P.length → ∃ F ∈ files, i ∈ F.defs)
    (hsep : ∀ F ∈ files, F.ok (Rules.full movedOnTrue) P = true) (hlink : ∀ F ∈ files, F.agrees P = true)
    (f : Nat) (fn : Fn) (hf : P[f]? = some fn) (hm : fn.params = []) (fuel : Nat) (orc : Nat → Bool) :
    run P f fuel orc ≠ .err :=
  core_sound movedOnTrue P (link_ok _ P files hcover hsep hlink) f fn hf hm fuel orc

/-! ## The link check is needed

`lib.c`: `void f(int *_Owned p) { free(p); }`. `main.c` declares it
`void f(int *p);` (a borrow), so its own check lets it free `x` after the call. -/

def libF : Fn := ⟨[.own], .unit, 1, .seq (.free 0) (.ret .unit)⟩
/-- `x = malloc(...); f(x); free(x); return;` -/
def mainF : Fn := ⟨[], .unit, 1, .seq (.new 0) (.seq (.call .none .shr 1 [0]) (.seq (.free 0) (.ret .unit)))⟩
def twoFiles : Prog := [mainF, libF]
def mainFile : File := ⟨[mainF.sig, ⟨[.shr], .unit⟩], [0]⟩
def libFile : File := ⟨[mainF.sig, libF.sig], [1]⟩

theorem twoFiles_separately_ok :
    mainFile.ok (Rules.full true) twoFiles = true ∧ libFile.ok (Rules.full true) twoFiles = true := by decide
theorem twoFiles_disagree : mainFile.agrees twoFiles = false := by decide
theorem twoFiles_double_free : (run twoFiles 0 20 fun _ => false).isErr = true := by decide

/-- The same files with `main.c` declaring `f` as it is defined: `main.c` is rejected. -/
def mainFile' : File := ⟨[mainF.sig, libF.sig], [0]⟩
theorem mainFile'_rejected : mainFile'.ok (Rules.full true) twoFiles = false := by decide

/-- A program that is accepted under agreeing declarations: `main` frees `x` itself. -/
def mainG : Fn := ⟨[], .unit, 1, .seq (.new 0) (.seq (.call .none .shr 1 [0]) (.seq (.free 0) (.ret .unit)))⟩
def libG : Fn := ⟨[.shr], .unit, 1, .seq (.read 0 0) (.ret .unit)⟩
def goodFiles : Prog := [mainG, libG]
def goodMain : File := ⟨goodFiles.map Fn.sig, [0]⟩
def goodLib : File := ⟨goodFiles.map Fn.sig, [1]⟩

theorem goodFiles_ok : goodMain.ok (Rules.full true) goodFiles = true ∧ goodLib.ok (Rules.full true) goodFiles = true ∧
    goodMain.agrees goodFiles = true ∧ goodLib.agrees goodFiles = true := by decide

theorem goodFiles_sound (fuel : Nat) (orc : Nat → Bool) : run goodFiles 0 fuel orc ≠ .err := by
  refine link_sound true goodFiles [goodMain, goodLib] ?_ ?_ ?_ 0 mainG rfl rfl fuel orc
  · intro i hi
    have : i < 2 := hi
    match i, this with
    | 0, _ => exact ⟨goodMain, by simp, by decide⟩
    | 1, _ => exact ⟨goodLib, by simp, by decide⟩
  · intro F hF; simp at hF; rcases hF with rfl | rfl
    · exact goodFiles_ok.1
    · exact goodFiles_ok.2.1
  · intro F hF; simp at hF; rcases hF with rfl | rfl
    · exact goodFiles_ok.2.2.1
    · exact goodFiles_ok.2.2.2

#print axioms link_sound
#print axioms goodFiles_sound

end SafeC.Core
