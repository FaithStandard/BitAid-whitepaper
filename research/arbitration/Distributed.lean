import Collateral
import Quorums

/- Per-source agreement over an arbitrary number of successful batches.
   Ledger consistency is required per honest signer. Different signers
   need not have identical ledgers. Rejected batches are stutters. -/
namespace Bitaid.Distributed
open Bitaid.Collateral Bitaid.Doors

inductive Ext : Ledger → Ledger → Prop
  | refl (l : Ledger) : Ext l l
  | next {l m n : Ledger} {batch : List Entry} :
    Ext l m → reserve m batch = some n → Ext l n

theorem persistent {l m : Ledger} (steps : Ext l m) (key value : Nat)
    (seen : l key = some value) : m key = some value := by
  induction steps with
  | refl => exact seen
  | next _ h ih => exact preserves _ _ _ h key value ih

def Ordered (key x y : Nat) : Prop :=
  ∃ (l m : Ledger), l key = some x ∧ Ext l m ∧ m key = some y

theorem orderedEqual {key x y : Nat} (h : Ordered key x y) : x = y := by
  obtain ⟨l,m,lx,steps,my⟩ := h
  exact Option.some.inj ((persistent steps key x lx).symm.trans my)

-- A roster slot may participate in both decisions. Nonfaulty slots do
-- so only with the exact source records on one serialized timeline.
def Local (roster : List Member) (key x y : Nat) : Prop :=
  ∀ s ∈ roster, s.left = true → s.right = true → s.faulty = false →
    Ordered key x y ∨ Ordered key y x

theorem enoughOverlap (xs : List Member) (l r : Nat)
    (left : l ≤ count Member.left xs) (right : r ≤ count Member.right xs)
    (bound : xs.length + count Member.faulty xs < l+r) :
    ∃ s ∈ xs, s.left = true ∧ s.right = true ∧ s.faulty = false := by
  apply Classical.byContradiction
  intro no
  -- Apply the existing counting lemma to two distinct labels. Without
  -- an honest overlap its accounting premise is vacuous.
  have h : Accounted xs (.incident 0) (.incident 1) := by
    intro s mem a b c
    exact False.elim (no ⟨s,mem,a,b,c⟩)
  have := overlapBound xs _ _ h (by decide)
  omega

theorem sourceAgreement (xs : List Member) (key x y l r : Nat)
    (logs : Local xs key x y)
    (left : l ≤ count Member.left xs) (right : r ≤ count Member.right xs)
    (bound : xs.length + count Member.faulty xs < l+r) : x = y := by
  obtain ⟨s,mem,a,b,c⟩ := enoughOverlap xs l r left right bound
  rcases logs s mem a b c with f | rev
  · exact orderedEqual f
  · exact (orderedEqual rev).symm

-- The two quorum thresholds can differ. Pool-only protection for
-- a preferred quorum meeting an ordinary one on the same roster.
theorem mixedSource (xs : List Member) (key x y : Nat)
    (logs : Local xs key x y)
    (left : preferred xs.length ≤ count Member.left xs)
    (right : ordinary xs.length ≤ count Member.right xs)
    (bound : xs.length + count Member.faulty xs < preferred xs.length + ordinary xs.length) :
    x = y := sourceAgreement xs key x y _ _ logs left right bound

-- Without common membership a local log is insufficient. One reservation
-- per independent empty map can succeed for different decisions.
theorem separateLedgers (key x y : Nat) :
    ∃ l m : Ledger, reserve (fun _ => none) [(key,x)] = some l ∧
      reserve (fun _ => none) [(key,y)] = some m ∧ l key = some x ∧ m key = some y := by
  simp [reserve]

end Bitaid.Distributed
