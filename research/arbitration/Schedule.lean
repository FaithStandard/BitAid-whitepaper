import Std

/- Production schedule in arb.rs, ReviewSchedule::scaled(PROD,E).
   A shape below 3 eligible is a template only. Seating waits. -/
namespace Bitaid.Schedule

structure Rounds where
  first : Nat
  second : Nat
  third : Nat
  deriving DecidableEq, Repr

def size (r : Rounds) := r.first + r.second + r.third

def splitBudget (b : Nat) : Rounds :=
  let n := b - 3
  let x := n * 27 / 87
  let y := n * 30 / 87
  let spare := n - (x+y+y)
  let dx := min (27-x) spare
  let dy := min (30-y) (spare-dx)
  ⟨3+x+dx, y+dy, y+(spare-dx-dy)⟩

def schedule (e : Nat) :=
  if e < 12 then Rounds.mk 3 0 0 else splitBudget (min 90 (4*e/5))

def expel (r : Rounds) := max 24 ((4*size r + 4)/5)

set_option maxHeartbeats 1500000 in
theorem splitExact (b : Nat) (lo : 9 ≤ b) (hi : b ≤ 90) :
    let r := splitBudget b
    size r = b ∧ 3 < r.first ∧ r.first ≤ 30 ∧ 0 < r.second ∧
      r.second ≤ 30 ∧ 0 < r.third ∧ r.third ≤ 30 := by
  dsimp [size, splitBudget]
  omega

theorem budgetExact (e : Nat) (lo : 12 ≤ e) :
    size (schedule e) = min 90 (4*e/5) := by
  rw [schedule, if_neg (by omega)]
  exact (splitExact _ (by omega) (by omega)).1

theorem replacementReserve (e : Nat) (lo : 12 ≤ e) :
    size (schedule e) + (e+4)/5 ≤ e := by
  rw [budgetExact e lo]
  omega

theorem fullFrom113 (e : Nat) : size (schedule e) = 90 ↔ 113 ≤ e := by
  by_cases h : 12 ≤ e
  · rw [budgetExact e h]; omega
  · rw [schedule, if_pos (by omega)]
    simp [size]; omega

example : schedule 28 = ⟨10,6,6⟩ := by decide
example : schedule 40 = ⟨12,10,10⟩ := by decide
example : schedule 113 = ⟨30,30,30⟩ := by decide
end Bitaid.Schedule
