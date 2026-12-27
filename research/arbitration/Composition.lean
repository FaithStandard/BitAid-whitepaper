import Schedule
import StagedReview

namespace Bitaid.Composition
open Schedule StagedReview

structure Sized (e : Nat) (r : Review) : Prop where
  active : 12 ≤ e
  first : (firstPanel r).length = (schedule e).first
  second : r.second.length = (schedule e).second
  third : r.third.length = (schedule e).third

theorem actualSize {e : Nat} {r : Review} (h : Sized e r) :
    (fullPanel r).length = min 90 (4*e/5) := by
  rw [← budgetExact e h.active]
  simp [fullPanel, throughSecond, h.first, h.second, h.third, size, Nat.add_assoc]

theorem supportBound (q : Vote → Nat) (xs : List Vote) (a : Nat) :
    support q xs a ≤ xs.length := by
  unfold support
  split
  · omega
  · simpa using List.count_le_length (a := a) (l := xs.map q)

theorem minimumRegistry {e : Nat} {r : Review} {a : Vote} {prior own : Bool}
    (h : Sized e r) (x : expulsionEligible r a prior own) : 30 ≤ e := by
  have n := actualSize h
  have b := supportBound Vote.fault (fullPanel r) a.fault
  have v := x.2.2.2.2.1
  omega

theorem distinctCounts (xs : List Nat) (a b : Nat) (d : a ≠ b) :
    xs.count a + xs.count b ≤ xs.length := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    by_cases ha : x = a
    · have hb : x ≠ b := by omega
      simp [ha, d]
      omega
    · by_cases hb : x = b <;> simp [ha, hb, Ne.symm d] <;> omega

theorem uniqueReversal {e : Nat} {r : Review} {a b : Vote} {q : Vote → Nat}
    (h : Sized e r) (x : reversed r a q) (y : reversed r b q) : q a = q b := by
  have n := actualSize h
  have lo := h.active
  have u := x.2.2
  have v := y.2.2
  apply Classical.byContradiction
  intro d
  have bound := distinctCounts ((fullPanel r).map q) (q a) (q b) d
  rw [List.length_map] at bound
  unfold support at u v
  split at u <;> split at v <;> omega

end Bitaid.Composition
