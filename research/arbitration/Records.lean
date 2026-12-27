import Unsigned
import Core.Foundation.Characterization

/- Draft #84: a complete, fixed canonical prefix through a buried block.
   Reorgs, missing anchors, roster replacement and authenticity must be
   handled before treating local data as a prefix. A fixed final D is essential.
   The hidden context represents a fact outside the log. -/
namespace Bitaid.Records
open Factoring Bitaid.Unsigned

structure Prefix where
  height : Nat
  posts : List Posting
  verdict : Option Nat

-- Append only strictly newer postings. An existing first verdict is immutable.
def Newer (p q : Prefix) : Prop :=
  p.height ≤ q.height ∧
  (∃ extra, q.posts = p.posts ++ extra ∧ ∀ x ∈ extra, p.height < x.height) ∧
  (q.verdict = p.verdict ∨
    (p.verdict = none ∧ ∃ t, q.verdict = some t ∧ p.height < t))

def chain : Growth Prefix where
  grow := Newer
  refl p := ⟨Nat.le_refl _, ⟨[], by simp, by simp⟩, Or.inl rfl⟩

def ended (d : Nat) (p : Prefix) :=
  claims d p.height (some p.posts) p.verdict = .noClaim

theorem fixedClaims (d : Nat) (p q : Prefix) (g : Newer p q)
    (closed : d + 1008 ≤ p.height) (a : Author) :
    claimed d q.posts a = claimed d p.posts a := by
  obtain ⟨extra,h,late⟩ := g.2.1
  have noneLate : claimed d extra a = false := by
    apply Bool.eq_false_iff.mpr
    intro yes
    obtain ⟨x,mem,v⟩ := List.any_eq_true.mp yes
    have := late x mem
    simp [valid] at v
    omega
  unfold claimed at *
  rw [h, List.any_append, noneLate, Bool.or_false]

theorem noClaimStable (d : Nat) (p q : Prefix) (g : Newer p q)
    (stop : ended d p) : ended d q := by
  obtain ⟨seat,close,rest⟩ := (noClaimIff ..).mp stop
  apply (noClaimIff ..).mpr
  rw [fixedClaims d p q g close .seat, fixedClaims d p q g close .caller]
  refine ⟨seat, Nat.le_trans close g.1, ?_⟩
  rcases rest with absent | ⟨late,h⟩
  · exact Or.inl absent
  right
  refine ⟨Nat.le_trans late g.1, ?_⟩
  rcases g.2.2 with eq | ⟨_,t,eq,after⟩
  · rw [eq]; exact h
  · rw [eq]; simp; omega

def Verifies (p : Prefix → Bool → Prop) :=
  Verifiable oracle () id chain.grow p

theorem characterize (p : Prefix → Bool → Prop) :
    Verifies p ↔ Determined p ∧ CertifiableGiven oracle () () p ∧
      Factoring.Monotone chain p := by
  have hc : Cohesive chain id := by
    intro l m h
    change l = m at h
    subst m
    exact .refl _
  exact characterization_cohesive (S := oracle) (G := chain) (eR := ())
    (eC := ()) oracle_closed () id trivial trivial hc p

theorem finalNoClaim (d : Nat) : Verifies (fun p _ => ended d p) := by
  apply (characterize _).mpr
  refine ⟨fun _ _ _ => Iff.rfl, ?_, ?_⟩
  · exact ⟨Unit, (), fun t _ => ended d t.1, trivial,
      fun _ _ => ⟨fun h => ⟨(),h⟩, fun ⟨_,h⟩ => h⟩⟩
  · exact fun p q _ h g => noClaimStable d p q g h

-- Absence before close changes even with an honest append-only record.
theorem earlyAbsenceTransient : ¬ Verifies (fun p _ => claimed 1008 p.posts .seat = false) := by
  intro h
  let p : Prefix := ⟨2015,[],none⟩
  let x : Posting := ⟨.seat,2016,true⟩
  let q : Prefix := ⟨2016,[x],none⟩
  have g : Newer p q := ⟨by decide, ⟨[x], rfl, by simp [p,x]⟩, Or.inl rfl⟩
  have bad : claimed 1008 q.posts .seat = false :=
    ((characterize _).mp h).2.2 p q false rfl g
  exact Bool.noConfusion (show true = false from bad)

-- Why a complete prefix matters. Filling a hole changes the answer at
-- precisely the same height. This pair does not satisfy Newer.
example : ended 1008 ⟨2016,[],none⟩ ∧
    ¬ ended 1008 ⟨2016,[⟨.seat,2016,true⟩],none⟩ := by
  unfold ended
  decide

end Bitaid.Records
