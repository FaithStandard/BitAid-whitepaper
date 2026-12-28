import Std

namespace Bitaid.Boundaries

-- Local invariant for a keeper before transaction-level consolidation.
theorem combinedCap (deposit bond seizure : Nat) (first : deposit ≤ bond)
    (second : seizure ≤ bond - deposit) : deposit + seizure ≤ bond := by
  omega

-- One payable output and a separate residual script below the relay floor.
def consolidated (award rest : Nat) :=
  if rest < 330 then award + rest else award

theorem dustBreaksCap (deposit bond rest : Nat) (payable : deposit + 330 ≤ bond)
    (positive : 0 < rest) (dust : rest < 330) :
    bond < deposit + consolidated (bond - deposit) rest := by
  rw [consolidated, if_pos dust]
  omega

-- A rise of at most 25,000 ppm with the prototype's minimum one-sat step.
def rise (fee ppm : Nat) :=
  if ppm = 0 then 0 else max 1 (fee * ppm / 1000000)

theorem stepBound (fee ppm : Nat) (cap : ppm ≤ 25000) :
    rise fee ppm ≤ max 1 (fee / 40) := by
  have h := Nat.mul_le_mul_left fee cap
  unfold rise
  split <;> omega

-- First 56 full-pressure ticks, before the first weekly halving.
-- Each tick adds at least one sat. No saturation at these small values.
def firstWeek : Nat → Nat
  | 0 => 1
  | n + 1 => firstWeek n + rise (firstWeek n) 25000

theorem minimumRise (n : Nat) : n + 1 ≤ firstWeek n := by
  induction n with
  | zero => exact Nat.le_refl _
  | succ n ih =>
    rw [firstWeek]
    have h : 1 ≤ rise (firstWeek n) 25000 := by
      simp [rise]
      exact Nat.le_max_left _ _
    omega

example : 16 * 1 < firstWeek 56 := by
  have h := minimumRise 56
  omega

end Bitaid.Boundaries
