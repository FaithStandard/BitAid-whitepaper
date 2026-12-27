import Credit
import Core.Foundation.Characterization

namespace Bitaid.Disclosure
open Credit Factoring

-- Complete replay under fixed caps. A history extension does not
-- model insertion of a missing earlier record or chain replacement.
def growth (cap : Nat → Nat) : Growth Book where
  grow b a := ∃ xs : List Event, xs.foldl (step cap) b = a
  refl _ := ⟨[],rfl⟩

-- The extra context is the amount privately owed outside this record.
abbrev Claim := Book → Nat → Prop
def durable (cap : Nat → Nat) (p : Claim) :=
  Verifiable oracle () id (growth cap).grow p

theorem factors (cap : Nat → Nat) (p : Claim) :
    durable cap p ↔ Determined p ∧ CertifiableGiven oracle () () p ∧
      Factoring.Monotone (growth cap) p := by
  have hc : Cohesive (growth cap) id := by
    intro l m h
    change l = m at h
    subst m
    exact .refl _
  exact characterization_cohesive (S := oracle) (G := growth cap) (eR := ())
    (eC := ()) oracle_closed () id trivial trivial hc p

theorem historicalCredit (cap : Nat → Nat) (r : Nat) :
    durable cap (fun b _ => b.used r = true) := by
  apply (factors cap _).mpr
  refine ⟨fun _ _ _ => Iff.rfl, ?_, ?_⟩
  · exact ⟨Unit, (), fun t _ => t.1.used r = true, trivial,
      fun _ _ => ⟨fun h => ⟨(),h⟩,fun ⟨_,h⟩ => h⟩⟩
  · intro l m _ h g
    obtain ⟨xs,rfl⟩ := g
    induction xs generalizing l with
    | nil => exact h
    | cons e xs ih => exact ih _ (receiptPersists cap l e r h)

theorem hiddenDebt (cap : Nat → Nat) :
    ¬ durable cap (fun b privateDebt => b.outstanding + privateDebt = 0) := by
  intro h
  have eq := ((factors cap _).mp h).1 empty 0 1
  have bad : 1 = 0 := eq.mp rfl
  omega

theorem temporaryZero :
    ¬ durable (fun _ => 1) (fun b _ => b.outstanding = 0) := by
  intro h
  have mono := ((factors _ _).mp h).2.2
  have bad : 1 = 0 := mono empty (step (fun _ => 1) empty (.activate 0 0 1 0)) 0 rfl
    ⟨[.activate 0 0 1 0],rfl⟩
  omega

-- Even the sign of a partial dashboard error is unknowable:
-- omit an advance and the displayed amount is too small; omit a
-- repayment and it is too large. Same visible events both ways.
def view (xs : List Event) := (xs.foldl (step (fun _ => 10)) empty).outstanding

theorem gap :
    let a := Event.activate 0 0 5 0
    view [a,.pay 0 7 3 0] < view [a] ∧ view [a] < view [a,.activate 1 0 3 0] := by
  decide

-- Two lenders reading the same snapshot do not reserve it.
theorem simultaneous :
    let a := Event.activate 0 0 4 0
    let b := Event.activate 1 1 4 0
    view [a] ≤ 5 ∧ view [b] ≤ 5 ∧ 5 < view [a,b] := by decide

end Bitaid.Disclosure
