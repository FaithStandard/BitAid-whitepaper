import Payout

namespace Bitaid.Payout

def collectSmall (cut : Nat) : List Row → Nat × List Row
  | [] => (0, [])
  | p :: ps =>
    let rest := collectSmall cut ps
    if p.2 < cut then (p.2 + rest.1, rest.2) else (rest.1, p :: rest.2)

theorem collected (cut : Nat) (xs : List Row) :
    (collectSmall cut xs).1 + total (collectSmall cut xs).2 = total xs := by
  induction xs with
  | nil => rfl
  | cons p ps ih =>
    simp only [collectSmall]
    split <;> simp only [total, List.map_cons, List.sum_cons] at * <;> omega

theorem retained (cut : Nat) (xs : List Row) :
    ∀ p ∈ (collectSmall cut xs).2, cut ≤ p.2 := by
  induction xs with
  | nil => simp [collectSmall]
  | cons p ps ih =>
    simp only [collectSmall]
    split
    · exact ih
    · simpa only [List.forall_mem_cons] using And.intro (show cut ≤ p.2 by omega) ih

def consolidate (cut : Nat) : List Row → List Row
  | [] => []
  | big :: ps =>
    let rest := collectSmall cut ps
    (big.1, big.2 + rest.1) :: rest.2

theorem consolidation_total (cut : Nat) (xs : List Row) :
    total (consolidate cut xs) = total xs := by
  cases xs with
  | nil => rfl
  | cons p ps =>
    have h := collected cut ps
    simp only [consolidate, total, List.map_cons, List.sum_cons] at *
    omega

def pay (v cut : Nat) (xs : List Row) :=
  consolidate cut (order (fun a b =>
    decide (a.2 > b.2 ∨ (a.2 = b.2 ∧ a.1 ≤ b.1))) (splitPot v xs))

theorem pay_total (v cut : Nat) (xs : List Row) (hd : 0 < total xs) :
    total (pay v cut xs) = v := by
  unfold pay
  rw [consolidation_total, perm_total (order_perm _ _), conserved _ _ hd]

def amount (xs : List Row) (i : Nat) := total (xs.filter fun p => p.1 == i)

theorem tie_order : pay 1000 330 [(0,1),(1,1),(2,1)] = [(0,334),(1,333),(2,333)] := by
  decide

theorem larger_pot_smaller_share :
    let w := [(0,5),(1,3),(2,1)]
    pay 3604 330 w = [(0,2002),(1,1201),(2,401)] ∧
    pay 3605 330 w = [(0,2003),(1,1202),(2,400)] := by
  decide

theorem cutoff_transition :
    pay 988 330 [(0,2),(1,1)] = [(0,988)] ∧
    pay 989 330 [(0,2),(1,1)] = [(0,659),(1,330)] := by
  decide

end Bitaid.Payout
