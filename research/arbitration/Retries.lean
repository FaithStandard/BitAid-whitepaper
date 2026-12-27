import Flags

namespace Bitaid.Retries

-- Independently sampled full permutations, with unused suffixes retained
-- for a common denominator. Only preliminary clearances permit retry here.
-- t possible orders, c preliminary clearances, w directional reversals.
def factor (t c : Nat) : Nat → Nat
  | 0 => 0
  | n+1 => t^n + c * factor t c n

theorem telescope (t c n : Nat) :
    factor t c n * t + c^n = factor t c n * c + t^n := by
  induction n with
  | zero => simp [factor]
  | succ n ih =>
    have h := congrArg (fun x => c*x) ih
    simp only [Nat.mul_add] at h
    simp only [factor, Nat.add_mul, Nat.pow_succ]
    simp only [Nat.mul_comm, Nat.mul_left_comm] at h ⊢
    omega

def wins (t c w n : Nat) := factor t c n * w

theorem recurrence (t c w n : Nat) :
    wins t c w (n+1) = t^n*w + c*wins t c w n := by
  simp only [wins,factor,Nat.add_mul,Nat.mul_assoc]

-- After n tries the probability is wins / t^n. This uses no division
-- and remains true for zero retries and degenerate order counts.
theorem exact (t c w n : Nat) :
    wins t c w n * t + c^n*w = wins t c w n * c + t^n*w := by
  have h := congrArg (fun x => x*w) (telescope t c n)
  simp only [Nat.add_mul] at h
  unfold wins
  simp only [Nat.mul_comm,Nat.mul_left_comm] at h ⊢
  exact h

theorem ceiling (t c w n : Nat) :
    wins t c w n * (t-c) ≤ t^n*w := by
  rw [Nat.mul_sub]
  have := exact t c w n
  omega

-- Every initiated attempt is fully funded. Normalize expected gross
-- payments and expected stakes to the same order count. At most twice
-- the stake returns on success, zero on a full-cost clearance.
theorem noPositiveExpectation (t c w n stake : Nat) (low : 2*w ≤ t) :
    wins t c w n * (2*stake) ≤ factor t c n * t * stake := by
  have h := Nat.mul_le_mul_right stake (Nat.mul_le_mul_left (factor t c n) low)
  unfold wins
  simp only [Nat.mul_assoc,Nat.mul_comm,Nat.mul_left_comm] at h ⊢
  exact h

end Bitaid.Retries
