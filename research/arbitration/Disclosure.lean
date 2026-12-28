-- Exploratory only. The declared financing proposal is outside the specification.
import Credit

namespace Bitaid.Disclosure
open Credit

-- Complete replay under fixed caps. A history extension does not
-- model insertion of a missing earlier record or chain replacement.
def durable (cap : Nat → Nat) (p : Book → Nat → Prop) : Prop :=
  (∀ l x y, p l x ↔ p l y) ∧
  (∀ l m x, p l x → (∃ xs : List Event, xs.foldl (step cap) l = m) → p m x)

theorem historicalCredit (cap : Nat → Nat) (r : Nat) :
    durable cap (fun b _ => b.used r = true) := by
  refine ⟨fun _ _ _ => Iff.rfl, ?_⟩
  intro l m _ h g
  obtain ⟨xs,rfl⟩ := g
  induction xs generalizing l with
  | nil => exact h
  | cons e xs ih => exact ih _ (receiptPersists cap l e r h)

theorem hiddenDebt (cap : Nat → Nat) :
    ¬ durable cap (fun b privateDebt => b.outstanding + privateDebt = 0) := by
  intro h
  have eq := h.1 empty 0 1
  have bad : 1 = 0 := eq.mp rfl
  omega

theorem temporaryZero :
    ¬ durable (fun _ => 1) (fun b _ => b.outstanding = 0) := by
  intro h
  have mono := h.2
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
