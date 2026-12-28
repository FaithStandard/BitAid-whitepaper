import Std

/- Package 01, §11.4.1. Exact rates in basis points of an individual
   aggressor's portion. A good-faith percentage is in whole percent.
   Eligibility, contributor identities and coverage are upstream facts. -/
namespace Bitaid.Capture

def attempt (identified : Bool) (eligible : Bool) (gf : Nat) :=
  if eligible then (if identified then 40 else 50) * gf else 0

def partialPay (identified eligible : Bool) (gf : Nat) :=
  (if identified then 1000 else 0) + attempt identified eligible gf

theorem attemptBound (i e : Bool) (g : Nat) (ok : g ≤ 100) :
    partialPay i e g ≤ 5000 := by
  cases i <;> cases e <;> simp [partialPay, attempt] <;> omega

theorem identificationPremium (g : Nat) (ok : g ≤ 100) :
    partialPay true true g = partialPay false true g + 10 * (100 - g) := by
  simp [partialPay, attempt]
  omega

-- Exact transfer numerator over 100 times the positive wait duration.
-- A simultaneous handoff uses one virtual unit of coverage.
def transfer (wait paid : Nat) := 67 * wait + 33 * paid

theorem transferBalance (w p : Nat) (ok : p ≤ w) :
    transfer w p + 33 * (w - p) = 100 * w := by
  unfold transfer
  omega

theorem fullIff (w p : Nat) : transfer w p = 100 * w ↔ p = w := by
  unfold transfer
  omega

theorem transferBeatsAttempt (w p : Nat) (positive : 0 < w)
    (i e : Bool) (g : Nat) (ok : g ≤ 100) :
    partialPay i e g * w < 100 * transfer w p := by
  have bound := Nat.mul_le_mul_right w (attemptBound i e g ok)
  unfold transfer
  omega

-- The grid assigns protection to seat 2 and capture to seats 0 and 1.
-- 200,000,000 sats makes all fixture amounts integral before rounding.
def grid (kind share gf : Nat) : Nat × Nat × Nat × Nat :=
  let a := if kind = 0 then 0 else share * 20000
  let protection := 200000000 - a
  let scaled := a / 10000
  let rates : Nat × Nat := match kind with
    | 0 | 1 | 2 => (0, 0)
    | 3 => (attempt false true gf, 0)
    | 4 => (attempt true true gf, 1000)
    | 5 | 6 | 7 => (attempt true false gf, 1000)
    | 8 => (5000, 0)
    | 9 | 15 | 16 | 17 => (6700, transfer 100 100 - 6700)
    | 10 => (6700, 0)
    | 11 => (6700, transfer 100 25 - 6700)
    | 12 => (10000, 0)
    | 13 | 18 => (transfer 100 50, 1650)
    | 14 => (2500, 500)
    | _ => (0, 0)
  let x := scaled * rates.1
  let y := scaled * rates.2
  (x, y, protection, a - x - y)

end Bitaid.Capture
