-- Exploratory only. The declared financing proposal is outside the specification.
import Credit

namespace Bitaid.Balances
open Credit

def total (b : Book) : Nat → Nat
  | 0 => 0
  | n+1 => total b n + balance b n

theorem changeOne (before after : Book) (i n : Nat)
    (other : ∀ j, j ≠ i → balance before j = balance after j) :
    total before n + (if i < n then balance after i else 0) =
    total after n + (if i < n then balance before i else 0) := by
  induction n with
  | zero => simp [total]
  | succ n ih =>
    rw [total,total]
    by_cases h : n = i
    · subst n; simp at ih ⊢; omega
    · have := other n h
      split <;> split at ih <;> omega

def consistent (b : Book) :=
  b.advanced = b.repaid + b.outstanding ∧
  ∃ cutoff, ∀ n ≥ cutoff, total b n = b.outstanding

theorem initial : consistent empty := by
  refine ⟨rfl,0,?_⟩
  intro n _
  induction n with
  | zero => rfl
  | succ n ih => rw [total,ih (Nat.zero_le _)]; rfl

theorem update (b a : Book) (i : Nat) (ok : consistent b)
    (others : ∀ j, j ≠ i → a.loan j = b.loan j)
    (credit : a.advanced + b.repaid + balance b i =
              b.advanced + a.repaid + balance a i)
    (counter : a.outstanding = b.outstanding + balance a i - balance b i) :
    consistent a := by
  obtain ⟨prior,k,big⟩ := ok
  have all (n : Nat) (hn : max k (i+1) ≤ n) :
      total a n + balance b i = b.outstanding + balance a i := by
    have ch := changeOne a b i n (fun j hj => by simp [balance,others j hj])
    simpa [show i < n by omega,big n (by omega)] using ch
  have witness := all _ (Nat.le_refl _)
  refine ⟨by omega,max k (i+1),?_⟩
  intro n hn
  have := all n hn
  omega

theorem preserved (cap : Nat → Nat) (b : Book) (e : Event) (ok : consistent b) :
    consistent (step cap b e) := by
  cases e with
  | collateralMove => exact ok
  | activate i o a c =>
    simp only [step]
    split
    · rename_i h
      apply update b _ i ok
      · intro j ne; simp [ne]
      · simp [balance,h.1]; omega
      · simp [balance,h.1]
    · exact ok
  | pay i r p c =>
    simp only [step]
    cases h : b.loan i with
    | none => exact ok
    | some x =>
      simp only
      split
      · rename_i good
        apply update b _ i ok
        · intro j ne; simp [ne]
        · simp [balance,h]; omega
        · simp [balance,h]; omega
      · exact ok

theorem history (cap : Nat → Nat) (xs : List Event) :
    consistent (xs.foldl (step cap) empty) := by
  have aux (b : Book) (ok : consistent b) : consistent (xs.foldl (step cap) b) := by
    induction xs generalizing b with
    | nil => exact ok
    | cons x xs ih => exact ih _ (preserved cap b x ok)
  exact aux empty initial

end Bitaid.Balances
