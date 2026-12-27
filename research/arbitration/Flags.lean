import Schedule

namespace Bitaid.Flags
open Schedule

def budget (fee eligible : Nat) :=
  3 * fee * size (schedule (max 12 eligible))

theorem quote (fee eligible : Nat) :
    budget fee eligible = 3 * fee * min 90 (4 * max 12 eligible / 5) := by
  unfold budget
  rw [budgetExact _ (by omega)]

theorem costBounds (fee eligible : Nat) :
    27*fee ≤ budget fee eligible ∧ budget fee eligible ≤ 270*fee := by
  rw [quote]
  have low := Nat.mul_le_mul_left (3*fee)
    (show 9 ≤ min 90 (4 * max 12 eligible / 5) by omega)
  have high := Nat.mul_le_mul_left (3*fee)
    (show min 90 (4 * max 12 eligible / 5) ≤ 90 by omega)
  omega

-- All amounts are pre-merge. The caller supplies the amount actually
-- left for this priority after earlier claims. No current fee repricing.
def back (paid available : Nat) := min paid available
def prize (stake paid available : Nat) := min stake (available - back paid available)
def returned (stake paid available : Nat) :=
  (stake - paid) + back paid available + prize stake paid available

theorem seizureConserved (stake paid available : Nat) :
    back paid available + prize stake paid available = min (paid+stake) available := by
  unfold prize back
  omega

theorem netBound (stake paid available : Nat) (ok : paid ≤ stake) :
    returned stake paid available ≤ 2*stake := by
  unfold returned prize back
  omega

theorem fullReturn (stake paid available : Nat) (ok : paid ≤ stake) :
    returned stake paid available = 2*stake ↔ paid+stake ≤ available := by
  unfold returned prize back
  omega

theorem twoTries (first stake paid available : Nat) (ok : paid ≤ stake)
    (noRise : stake ≤ first) :
    returned stake paid available ≤ first + stake := by
  have := netBound stake paid available ok
  omega

-- This counts distinct charged attempts. A pending stage, replacement
-- or refunded duplicate is not an attempt. Costs may vary per flag.
theorem repeatedCost (fees : List (Nat × Nat)) :
    27 * (fees.map Prod.fst).sum ≤
      (fees.map (fun x => budget x.1 x.2)).sum := by
  induction fees with
  | nil => simp
  | cons x xs ih =>
    have := (costBounds x.1 x.2).1
    simp only [List.map_cons,List.sum_cons]
    omega

-- One case. An attempt number is a logical identifier. Its status is
-- supplied by replay. Only unanimous preliminary clearance resets here.
inductive Status where
  | openForFlag
  | pending (amount : Nat)
  | done
  deriving DecidableEq

structure State where
  epoch : Nat
  status : Status
  deriving DecidableEq

inductive Event where
  | fund (amount : Nat)
  | clearThree (epoch : Nat)
  | finish (epoch : Nat)
  | wait

def step (s : State) (e : Event) : State :=
  match s.status, e with
  | .openForFlag, .fund a => ⟨s.epoch,.pending a⟩
  | .pending _, .clearThree i =>
    if i = s.epoch then ⟨s.epoch+1,.openForFlag⟩ else s
  | .pending _, .finish i => if i = s.epoch then ⟨s.epoch,.done⟩ else s
  | _, _ => s

theorem noReplacement (i a b : Nat) :
    step ⟨i,.pending a⟩ (.fund b) = ⟨i,.pending a⟩ := rfl

theorem delay (s : State) : step s .wait = s := by
  cases s with
  | mk i st => cases st <;> rfl

theorem fresh (i a b : Nat) :
    step (step ⟨i,.pending a⟩ (.clearThree i)) (.fund b) =
      ⟨i+1,.pending b⟩ := by simp [step]

theorem stale (i j a : Nat) (old : j < i) :
    step ⟨i,.pending a⟩ (.clearThree j) = ⟨i,.pending a⟩ ∧
    step ⟨i,.pending a⟩ (.finish j) = ⟨i,.pending a⟩ := by
  simp [step, Nat.ne_of_lt old]

end Bitaid.Flags
