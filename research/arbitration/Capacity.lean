import Std

namespace Bitaid.Capacity

-- Personal case units after filtering for eligibility. Each supply
-- element represents a distinct free outpoint, even for equal amounts.
def unit (value tenths fee : Nat) := max (2*value) (tenths*fee/10)

theorem exactMinimum (v t f x : Nat) :
    unit v t f ≤ x ↔ 2*v ≤ x ∧ t*f/10 ≤ x := by
  unfold unit
  omega

def count (k : Nat) : List Nat → Nat
  | [] => 0
  | x::xs => (if k ≤ x then 1 else 0) + count k xs

def covers (needs funds : List Nat) := ∀ k, count k needs ≤ count k funds

-- A complete assignment after ordering both lists largest first.
def pair : List Nat → List Nat → Bool
  | [], _ => true
  | _::_, [] => false
  | x::xs, y::ys => decide (x ≤ y) && pair xs ys

def descending : List Nat → Prop
  | [] => True
  | x::xs => (∀ y ∈ xs, y ≤ x) ∧ descending xs

theorem noneAbove (k : Nat) (xs : List Nat) (low : ∀ x ∈ xs, x < k) :
    count k xs = 0 := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    have h := low x (by simp)
    rw [count, if_neg (by omega), ih (fun y hy => low y (by simp [hy]))]

theorem necessary (ns fs : List Nat) (ok : pair ns fs = true) : covers ns fs := by
  intro k
  induction ns generalizing fs with
  | nil => simp [count]
  | cons x xs ih =>
    cases fs with
    | nil => contradiction
    | cons y ys =>
      simp [pair] at ok
      have := ih ys ok.2
      rw [count,count]
      split <;> split <;> omega

theorem sufficient (ns fs : List Nat) (hn : descending ns) (hf : descending fs)
    (ok : covers ns fs) : pair ns fs = true := by
  induction ns generalizing fs with
  | nil => rfl
  | cons x xs ih =>
    cases fs with
    | nil =>
      have := ok x
      simp [count] at this
    | cons y ys =>
      have fit : x ≤ y := by
        apply Classical.byContradiction
        intro bad
        have h := ok x
        have z := noneAbove x ys (fun a ha => Nat.lt_of_le_of_lt (hf.1 a ha) (by omega))
        simp [count,bad,z] at h
      simp only [pair,decide_eq_true fit,Bool.true_and]
      apply ih ys hn.2 hf.2
      intro k
      by_cases hx : k ≤ x
      · have hy := Nat.le_trans hx fit
        have h := ok k
        simpa [count,hx,hy] using h
      · rw [noneAbove k xs (fun a ha => Nat.lt_of_le_of_lt (hn.1 a ha) (by omega))]
        exact Nat.zero_le _

theorem exactFit (ns fs : List Nat) (hn : descending ns) (hf : descending fs) :
    pair ns fs = true ↔ covers ns fs := ⟨necessary ns fs,sufficient ns fs hn hf⟩

theorem balance (ns fs : List Nat) (ok : pair ns fs = true) :
    ns.sum ≤ fs.sum ∧ ns.length ≤ fs.length := by
  induction ns generalizing fs with
  | nil => simp
  | cons x xs ih =>
    cases fs with
    | nil => contradiction
    | cons y ys =>
      simp [pair] at ok
      have := ih ys ok.2
      simp only [List.sum_cons,List.length_cons]
      omega

theorem fragmentation :
    [3,3].sum = [4,2].sum ∧ pair [3,3] [4,2] = false ∧
    pair [3,3] [6] = false ∧ pair [3,3] [3,3] = true := by decide

theorem permCount {a b : List Nat} (perm : a.Perm b) (k : Nat) :
    count k a = count k b := by
  induction perm with
  | nil => rfl
  | cons _ _ ih => simp only [count, ih]
  | swap => simp only [count]; omega
  | trans _ _ h g => exact h.trans g

-- If any ordering can fund all seats, the descending pairing works.
theorem complete (ns fs : List Nat) (hn : descending ns) (hf : descending fs) :
    pair ns fs = true ↔ ∃ a b, ns.Perm a ∧ fs.Perm b ∧ pair a b = true := by
  constructor
  · intro ok
    exact ⟨ns,fs,List.Perm.refl _,List.Perm.refl _,ok⟩
  · rintro ⟨a,b,x,y,ok⟩
    apply sufficient ns fs hn hf
    intro k
    rw [permCount x k,permCount y k]
    exact necessary a b ok k

end Bitaid.Capacity
