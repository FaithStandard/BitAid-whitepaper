import Review
import Schedule

namespace Bitaid.Coalition
open Schedule

-- Fixed eligible population, full participation, one binary fault
-- disagreement, preliminary included. An order counts supporters in
-- each prefix of a permutation. Steps are exactly zero or one.
structure Order (e k : Nat) where
  tally : Nat → Nat
  start : tally 0 = 0
  finish : tally e = k
  step : ∀ i j, i ≤ j → tally i ≤ tally j ∧ tally j ≤ tally i + (j-i)

def early (e k : Nat) (h : k ≤ e) : Order e k :=
  ⟨fun i => min i k, by simp, by dsimp; omega, by intros; dsimp; omega⟩

def late (e k : Nat) (h : k ≤ e) : Order e k :=
  ⟨fun i => i - (e-k), by simp, by dsimp; omega, by intros; dsimp; omega⟩

def passes {e k : Nat} (o : Order e k) :=
  let r := schedule e
  0 < o.tally 3 ∧ r.first ≤ 2*o.tally r.first ∧
  r.first + r.second ≤ 2*o.tally (r.first+r.second) ∧
  overturn (size r) (o.tally (size r))

theorem shape (e : Nat) (h : 12 ≤ e) :
    let r := schedule e
    4 ≤ r.first ∧ 9 ≤ size r ∧ size r ≤ e := by
  have b := budgetExact e h
  have a : 3 < (schedule e).first := by
    rw [schedule, if_neg (by omega)]
    exact (splitExact _ (by omega) (by omega)).2.1
  dsimp
  omega

theorem possible (e k : Nat) (lo : 12 ≤ e) (h : k ≤ e) :
    (∃ o : Order e k, passes o) ↔ 2*size (schedule e) ≤ 3*k := by
  obtain ⟨a,b,c⟩ := shape e lo
  constructor
  · rintro ⟨o,ho⟩
    have d := ho.2.2.2
    unfold overturn at d
    have bound := (o.step _ e c).1
    rw [o.finish] at bound
    omega
  · intro enough
    refine ⟨early e k h,?_⟩
    simp only [passes,early,overturn,size] at *
    omega

theorem guaranteed (e k : Nat) (lo : 12 ≤ e) (h : k ≤ e) :
    (∀ o : Order e k, passes o) ↔ e-k ≤ 2 := by
  obtain ⟨a,b,c⟩ := shape e lo
  constructor
  · intro all
    have pre := (all (late e k h)).1
    simp only [late] at pre
    omega
  · intro few o
    have floor (i : Nat) (hi : i ≤ e) : i ≤ o.tally i + 2 := by
      have hh := (o.step i e hi).2
      rw [o.finish] at hh
      omega
    let r := schedule e
    have f := floor r.first (by unfold size at c; unfold r; omega)
    have s := floor (r.first+r.second) (by unfold size at c; unfold r; omega)
    have p := floor 3 (by omega)
    have t := floor _ c
    simp only [passes,overturn,r] at *
    unfold size at *
    omega

theorem strongPossible (e k : Nat) (lo : 12 ≤ e) (h : k ≤ e) :
    (∃ o : Order e k, passes o ∧ expelBar (size (schedule e)) (o.tally (size (schedule e)))) ↔
      24 ≤ size (schedule e) ∧ 24 ≤ k ∧ 4*size (schedule e) ≤ 5*k := by
  obtain ⟨a,b,c⟩ := shape e lo
  constructor
  · rintro ⟨o,_,strong⟩
    have bound := (o.step _ e c).1
    rw [o.finish] at bound
    have upper := (o.step 0 (size (schedule e)) (by omega)).2
    rw [o.start] at upper
    unfold expelBar at strong
    omega
  · intro enough
    refine ⟨early e k h,?_⟩
    simp only [passes,early,overturn,expelBar,size] at *
    omega

theorem strongGuaranteed (e k : Nat) (lo : 12 ≤ e) (h : k ≤ e) :
    (∀ o : Order e k, passes o ∧ expelBar (size (schedule e)) (o.tally (size (schedule e)))) ↔
      e-k ≤ 2 ∧ 24 + (e-k) ≤ size (schedule e) := by
  obtain ⟨_,_,cap⟩ := shape e lo
  constructor
  · intro all
    have few := (guaranteed e k lo h).mp (fun o => (all o).1)
    have strong := (all (late e k h)).2.1
    simp only [late] at strong
    omega
  · rintro ⟨few, floor⟩ o
    refine ⟨(guaranteed e k lo h).mpr few o, ?_⟩
    have bound := (o.step _ e cap).2
    rw [o.finish] at bound
    unfold expelBar
    omega

-- Distinct, final findings only. The prior strike predicate is supplied
-- by policy. This is the ordinary §12 route, excluding probation rules.
structure Event where
  id : Nat
  wrongVote : Nat → Prop
  prior : Nat → Prop
  scheduled : Nat
  support : Nat

def exposed (x : Event) (s : Nat) :=
  x.wrongVote s ∧ x.prior s ∧ expelBar x.scheduled x.support

theorem acrossCases (xs : List Event) (s : Nat)
    (clean : ∀ x ∈ xs, ¬ x.wrongVote s) :
    ¬ ∃ x ∈ xs, exposed x s := by
  rintro ⟨x,h,w⟩
  exact clean x h w.1

theorem needsEarlierCase (xs : List Event) (x : Event) (s : Nat)
    (history : x.prior s → ∃ y ∈ xs, y.id ≠ x.id ∧ y.wrongVote s)
    (hit : exposed x s) :
    ∃ y ∈ xs, y.id ≠ x.id ∧ y.wrongVote s ∧ x.wrongVote s := by
  obtain ⟨y,h,d,w⟩ := history hit.2.1
  exact ⟨y,h,d,w,hit.1⟩

end Bitaid.Coalition
