import Std

namespace Bitaid.Payout

abbrev Row := Nat × Nat

def total (xs : List Row) := (xs.map Prod.snd).sum

def insertRow (le : Row → Row → Bool) (x : Row) : List Row → List Row
  | [] => [x]
  | y :: ys => if le x y then x :: y :: ys else y :: insertRow le x ys

def order (le : Row → Row → Bool) (xs : List Row) := xs.foldr (insertRow le) []

theorem insert_perm (le : Row → Row → Bool) (x : Row) (xs : List Row) :
    (insertRow le x xs).Perm (x :: xs) := by
  induction xs with
  | nil => exact List.Perm.refl _
  | cons y ys ih =>
    rw [insertRow]
    split
    · exact List.Perm.refl _
    · exact (ih.cons y).trans (List.Perm.swap _ _ _)

theorem order_perm (le : Row → Row → Bool) (xs : List Row) :
    (order le xs).Perm xs := by
  induction xs with
  | nil => exact List.Perm.refl _
  | cons x xs ih => exact (insert_perm le x (order le xs)).trans (ih.cons x)

def ranked (v d : Nat) (xs : List Row) :=
  order (fun a b =>
    decide (a.2 % d > b.2 % d ∨ (a.2 % d = b.2 % d ∧ a.1 ≤ b.1))) (xs.map fun p => (p.1, v * p.2))

theorem perm_total {xs ys : List Row} (h : xs.Perm ys) : total xs = total ys := by
  induction h with
  | nil => rfl
  | cons _ _ ih => simp only [total, List.map_cons, List.sum_cons] at *; omega
  | swap => simp [total, Nat.add_left_comm]
  | trans _ _ h₁ h₂ => exact h₁.trans h₂

theorem ranked_total (v d : Nat) (xs : List Row) :
    total (ranked v d xs) = v * total xs := by
  unfold ranked
  rw [perm_total (order_perm _ _)]
  unfold total
  induction xs with
  | nil => simp
  | cons p ps ih => simp only [List.map_cons, List.sum_cons, Nat.mul_add, ih]

def floors (d : Nat) (xs : List Row) := (xs.map fun p => p.2 / d).sum
def residue (d : Nat) (xs : List Row) := (xs.map fun p => p.2 % d).sum

theorem decompose (d : Nat) (xs : List Row) :
    total xs = d * floors d xs + residue d xs := by
  induction xs with
  | nil => simp [total, floors, residue]
  | cons p ps ih =>
    have h := Nat.mod_add_div p.2 d
    simp only [total, floors, residue, List.map_cons, List.sum_cons, Nat.mul_add] at ih ⊢
    omega

theorem residue_bound (d : Nat) (hd : 0 < d) (xs : List Row) :
    residue d xs ≤ (d-1) * xs.length := by
  induction xs with
  | nil => simp [residue]
  | cons p ps ih =>
    have h := Nat.mod_lt p.2 hd
    simp only [residue, List.map_cons, List.sum_cons, List.length_cons, Nat.mul_succ] at ih ⊢
    omega

def distribute (d : Nat) : Nat → List Row → List Row
  | _, [] => []
  | k, p :: ps => (p.1, p.2 / d + if 0 < k then 1 else 0) ::
      distribute d (k-1) ps

theorem distributed (d k : Nat) (xs : List Row) (hk : k ≤ xs.length) :
    total (distribute d k xs) = floors d xs + k := by
  induction xs generalizing k with
  | nil => simp at hk; simp [hk, distribute, total, floors]
  | cons p ps ih =>
    rw [List.length_cons] at hk
    have h := ih (k-1) (by omega)
    simp only [distribute, total, floors, List.map_cons, List.sum_cons] at h ⊢
    split <;> omega

theorem quota (d k : Nat) (xs : List Row) :
    ∀ p ∈ distribute d k xs, ∃ q ∈ xs, p.1 = q.1 ∧
      (p.2 = q.2 / d ∨ p.2 = q.2 / d + 1) := by
  induction xs generalizing k with
  | nil => simp [distribute]
  | cons q qs ih =>
    intro p hp
    rw [distribute, List.mem_cons] at hp
    rcases hp with rfl | h
    · refine ⟨q, by simp, rfl, ?_⟩
      simp only
      split <;> omega
    · obtain ⟨r, hr, hq⟩ := ih (k-1) p h
      exact ⟨r, List.mem_cons_of_mem _ hr, hq⟩

def splitPot (v : Nat) (xs : List Row) :=
  let d := total xs
  let ys := ranked v d xs
  distribute d (v - floors d ys) ys

theorem conserved (v : Nat) (xs : List Row) (hd : 0 < total xs) :
    total (splitPot v xs) = v := by
  let d := total xs
  let ys := ranked v d xs
  have eq : d * v = d * floors d ys + residue d ys := by
    rw [← decompose, ranked_total, Nat.mul_comm d v]
  have low : floors d ys ≤ v := Nat.le_of_mul_le_mul_left (by omega) (show 0 < d from hd)
  have bound := residue_bound d hd ys
  have high : v - floors d ys ≤ ys.length := by
    apply Nat.le_of_mul_le_mul_left _ (show 0 < d from hd)
    rw [Nat.mul_sub]
    have := Nat.mul_le_mul_right ys.length (Nat.sub_le d 1)
    omega
  change total (distribute d (v - floors d ys) ys) = v
  rw [distributed _ _ _ high]
  omega

end Bitaid.Payout
