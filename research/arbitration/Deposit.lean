import Std

/- Accounting in satoshis BEFORE combining recipient outputs.
   Only eligible fee amounts in settlement order enter this model. -/
namespace Bitaid.Deposit

def fees (left : Nat) : List Nat → Nat × Nat
  | [] => (0, left)
  | f :: fs =>
    let x := min left f
    let rest := fees (left-x) fs
    (x + rest.1, rest.2)

theorem feesExact (d : Nat) (fs : List Nat) :
    (fees d fs).1 + (fees d fs).2 = d ∧ (fees d fs).2 = d - fs.sum := by
  induction fs generalizing d with
  | nil => simp [fees]
  | cons f fs ih =>
    have := ih (d - min d f)
    simp only [fees, List.sum_cons]
    omega

def slots (left : Nat) := min 20 (left / 330)
def budget (left i : Nat) :=
  let n := slots left
  if i < n then left / n + (if i < left % n then 1 else 0) else 0

def award (b cap : Nat) :=
  if 330 ≤ min b cap then min b cap else 0

theorem limits (b cap : Nat) :
    award b cap ≤ b ∧ award b cap ≤ cap ∧ (award b cap = 0 ∨ 330 ≤ award b cap) := by
  unfold award
  split <;> omega

-- Slot i has zero cap if absent. Changing any other cap cannot alter its pay.
theorem independent (left i : Nat) (c c' : Nat → Nat) (same : c i = c' i) :
    award (budget left i) (c i) = award (budget left i) (c' i) := by rw [same]

def total (f : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n+1 => total f n + f n

theorem prefixBudget (left k : Nat) (hk : k ≤ slots left) :
    total (budget left) k = k * (left / slots left) + min k (left % slots left) := by
  induction k with
  | zero => simp [total]
  | succ k ih =>
    rw [total, ih (by omega), Nat.succ_mul]
    simp only [budget, if_pos (show k < slots left by omega)]
    split <;> omega

theorem fullBudget (left : Nat) :
    total (budget left) (slots left) = if slots left = 0 then 0 else left := by
  rw [prefixBudget left _ (Nat.le_refl _)]
  split
  · rename_i h
    simp [h]
  · rename_i h
    rw [Nat.min_eq_right (Nat.le_of_lt (Nat.mod_lt left (Nat.pos_of_ne_zero h)))]
    exact Nat.div_add_mod left (slots left)

def paid (left : Nat) (caps : Nat → Nat) :=
  total (fun i => award (budget left i) (caps i)) (slots left)

theorem noOverdraw (left : Nat) (caps : Nat → Nat) : paid left caps ≤ left := by
  have bound (k : Nat) :
      total (fun i => award (budget left i) (caps i)) k ≤ total (budget left) k := by
    induction k with
    | zero => exact Nat.le_refl _
    | succ k ih => exact Nat.add_le_add ih (limits _ _).1
  unfold paid
  have h := bound (slots left)
  rw [fullBudget] at h
  split at h <;> omega

def refund (left : Nat) (caps : Nat → Nat) := left - paid left caps

theorem conserved (d : Nat) (fs : List Nat) (caps : Nat → Nat) :
    let ledger := fees d fs
    ledger.1 + paid ledger.2 caps + refund ledger.2 caps = d := by
  dsimp only [refund]
  have := noOverdraw (fees d fs).2 caps
  have h := (feesExact d fs).1
  omega

example : refund 80000 (fun i => if i = 0 then 4000 else 0) = 76000 := by decide
example : refund 80000 (fun _ => 3999) = 20 := by decide
example : refund 329 (fun _ => 500000) = 329 := by decide

end Bitaid.Deposit
