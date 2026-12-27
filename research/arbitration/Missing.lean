import StagedReview

namespace Bitaid.Missing
open StagedReview

-- One coordinate. Rank positive alternative IDs in canonical key order.
-- Zero denotes the original. A completion adds at most m votes in total.
abbrev Counts := Nat → Nat
def wins (a b x y : Nat) : Prop := y < x ∨ (x = y ∧ a < b)
def leader (c : Counts) (a : Nat) : Prop :=
  a ≠ 0 ∧ 0 < c a ∧ ∀ b, b ≠ 0 → b ≠ a → wins a b (c a) (c b)
def robust (c : Counts) (a m : Nat) : Prop :=
  a ≠ 0 ∧ 0 < c a ∧ ∀ b, b ≠ 0 → b ≠ a → wins a b (c a) (c b + m)
def addAll (c : Counts) (b m : Nat) : Counts :=
  fun i => if i = b then c i + m else c i

theorem sufficient {c t : Counts} {a m : Nat} (h : robust c a m)
    (bounds : ∀ i, c i ≤ t i ∧ t i ≤ c i + m) : leader t a := by
  obtain ⟨nz,pos,w⟩ := h
  have ha := bounds a
  refine ⟨nz, by omega, ?_⟩
  intro b ne diff
  have hb := bounds b
  have := w b ne diff
  unfold wins at *
  omega

-- Necessity assumes any rival can receive every missing vote.
theorem exactTest (c : Counts) (a m : Nat) :
    robust c a m ↔ ∀ b, leader (addAll c b m) a := by
  constructor
  · intro h b
    apply sufficient h
    intro i
    unfold addAll
    split <;> omega
  · intro h
    obtain ⟨nz,pos,_⟩ := h 0
    simp [addAll,nz] at pos
    refine ⟨nz,pos,?_⟩
    intro b ne diff
    simpa [addAll,Ne.symm diff] using (h b).2.2 b ne diff

-- Fixed alternatives only. The gate can be decided by the two extremes
-- if both extremes are feasible, regardless of other simultaneous votes.
def threshold (v scale target : Nat) := decide (target ≤ scale*v)

theorem endpoints (k m s t : Nat) :
    threshold k s t = threshold (k+m) s t ↔
      ∀ i, i ≤ m → threshold k s t = threshold (k+i) s t := by
  constructor
  · intro h i hi
    have low := Nat.mul_le_mul_left s (Nat.le_add_right k i)
    have high := Nat.mul_le_mul_left s (Nat.add_le_add_left hi k)
    unfold threshold at *
    by_cases h0 : t ≤ s*k
    · simp [h0, Nat.le_trans h0 low]
    · have h1 : ¬ t ≤ s*(k+m) := by simpa [h0] using h
      simp [h0, show ¬ t ≤ s*(k+i) by omega]
  · exact fun h => h m (Nat.le_refl _)

def v (p : Nat) : Vote := ⟨1,p⟩
def fixture (p : Nat) : Review :=
  ⟨fun _ => v 1, List.replicate 11 (v 1) ++ List.replicate 14 (v 2) ++ [v 0,v p],
    List.replicate 30 (v 1), List.replicate 30 (v 1)⟩

-- There are only two positive pay IDs in either completion.
set_option maxRecDepth 8192 in
set_option maxHeartbeats 2000000 in
theorem differentAnswers :
    stop (fixture 1) (v 1) = .final ∧ stop (fixture 2) (v 2) = .final ∧
    support Vote.pay (firstPanel (fixture 1)) 1 = 15 ∧
    support Vote.pay (firstPanel (fixture 1)) 2 = 14 ∧
    support Vote.pay (firstPanel (fixture 2)) 1 = 14 ∧
    support Vote.pay (firstPanel (fixture 2)) 2 = 15 ∧
    support Vote.pay (fullPanel (fixture 1)) 1 = 75 ∧
    support Vote.pay (fullPanel (fixture 2)) 2 = 15 ∧
    (fullPanel (fixture 1)).length = 90 ∧ (fullPanel (fixture 2)).length = 90 ∧
    threshold 75 3 180 = true ∧ threshold 15 3 180 = false := by decide

end Bitaid.Missing
