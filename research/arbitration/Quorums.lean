import Settlement

/- One funding outpoint, roster and key generation. Each list position
   represents a distinct member, shared across both decisions. -/
namespace Bitaid.Doors
open Bitaid.Settlement

def preferred (n : Nat) := (3*n+3)/4
def ordinary (n : Nat) := n/2+1

structure Member where
  left : Bool
  right : Bool
  faulty : Bool

abbrev count (p : Member → Bool) (xs : List Member) := xs.countP p

-- If an honest member signed both, the two signatures must correspond
-- to records along that member's one serialized log in either order.
def Later (a b : Spend) := ∃ (l : Log) (rs : List Request),
  l.spent = some a ∧ (rs.foldl step l).spent = some b

def Accounted (xs : List Member) (a b : Spend) : Prop :=
  ∀ x ∈ xs, x.left = true → x.right = true → x.faulty = false →
    Later a b ∨ Later b a

theorem overlapBound (xs : List Member) (a b : Spend)
    (ok : Accounted xs a b) (diff : a ≠ b) :
    count Member.left xs + count Member.right xs ≤ xs.length + count Member.faulty xs := by
  induction xs with
  | nil => simp [count]
  | cons x xs ih =>
    have tail : Accounted xs a b := fun y hy => ok y (List.mem_cons_of_mem _ hy)
    have h := ih tail
    have single : x.left = true → x.right = true → x.faulty = false → False := by
      intro hl hr hf
      rcases ok x (by simp) hl hr hf with ⟨l,rs,i,j⟩ | ⟨l,rs,i,j⟩
      · exact diff (oneSpend l rs a b i j)
      · exact diff (oneSpend l rs b a i j).symm
    unfold count at *
    rcases x with ⟨_ | _, _ | _, _ | _⟩ <;>
      simp at single ⊢ <;> omega

theorem preferredPair (xs : List Member) (a b : Spend) (ok : Accounted xs a b)
    (l : preferred xs.length ≤ count Member.left xs)
    (r : preferred xs.length ≤ count Member.right xs)
    (bound : xs.length + count Member.faulty xs < 2 * preferred xs.length) :
    a = b := by
  apply Classical.byContradiction
  intro diff
  have := overlapBound xs a b ok diff
  omega

theorem mixedPair (xs : List Member) (a b : Spend) (ok : Accounted xs a b)
    (l : preferred xs.length ≤ count Member.left xs)
    (r : ordinary xs.length ≤ count Member.right xs)
    (bound : xs.length + count Member.faulty xs < preferred xs.length + ordinary xs.length) :
    a = b := by
  apply Classical.byContradiction
  intro diff
  have := overlapBound xs a b ok diff
  omega

theorem fallbackPair (xs committee : List Member) (a b : Spend)
    (ok : Accounted xs a b) (guarded : Accounted committee a b)
    (size : committee.length = 5)
    (l : ordinary xs.length ≤ count Member.left xs)
    (r : ordinary xs.length ≤ count Member.right xs)
    (cl : count Member.left committee = 3) (cr : count Member.right committee = 3)
    (bound : xs.length + count Member.faulty xs < 2 * ordinary xs.length ∨
      count Member.faulty committee = 0) : a = b := by
  apply Classical.byContradiction
  intro diff
  have := overlapBound xs a b ok diff
  have hc := overlapBound committee a b guarded diff
  omega

theorem fiveSeats : preferred 5 = 4 ∧ ordinary 5 = 3 ∧
    2 * preferred 5 - 5 = 3 ∧ preferred 5 + ordinary 5 - 5 = 2 ∧
    2 * ordinary 5 - 5 = 1 := by decide

end Bitaid.Doors
