import Distributed

namespace Bitaid.Handoff
open Collateral Distributed Doors

-- Durable source reservations, indexed by a stable obligation ID.
-- Payload is the canonical decision, not a transaction ID that changes
-- when the source is re-locked. No assertion about key material.
def Includes (fresh old : Ledger) :=
  ∀ k a, old k = some a → fresh k = some a

-- Transition between serialized cuts. The outgoing ledger MUST be
-- sealed before activation. A stale snapshot is not the final cut.
inductive Path : Ledger → Ledger → Prop
  | start (l : Ledger) : Path l l
  | record {a b c batch} : Path a b → reserve b batch = some c → Path a c
  | rotate {a b c} : Path a b → Includes c b → Path a c

theorem survives {a b : Ledger} (p : Path a b) : Includes b a := by
  intro k v h
  induction p with
  | start => exact h
  | record _ ok ih => exact preserves _ _ _ ok k v ih
  | rotate _ copy ih => exact copy k v ih

theorem agrees {a b : Ledger} (p : Path a b) (k x y : Nat)
    (first : a k = some x) (later : b k = some y) : x = y :=
  Option.some.inj ((survives p k x first).symm.trans later)

-- The first set signed. The second set exported its durable state.
-- Every reliable exporter includes its own recorded decisions in the cut.
theorem exported (xs : List Member) (signers exporters : Nat) (k x : Nat)
    (cut : Ledger)
    (left : signers ≤ count Member.left xs)
    (right : exporters ≤ count Member.right xs)
    (enough : xs.length + count Member.faulty xs < signers + exporters)
    (faithful : ∀ s ∈ xs, s.left = true → s.right = true → s.faulty = false →
      cut k = some x) : cut k = some x := by
  obtain ⟨s,h,l,r,t⟩ := enoughOverlap xs signers exporters left right enough
  exact faithful s h l r t

-- No common member between epochs is needed if the carried record
-- reaches a reliable signer on every subsequent authorization.
theorem across (old fresh : List Member) (q e installed need k x y : Nat)
    (cut now : Ledger) (p : Path cut now)
    (signed : q ≤ count Member.left old)
    (reported : e ≤ count Member.right old)
    (outgoing : old.length + count Member.faulty old < q + e)
    (copy : ∀ s ∈ old, s.left = true → s.right = true → s.faulty = false →
      cut k = some x)
    (ready : installed ≤ count Member.left fresh)
    (asked : need ≤ count Member.right fresh)
    (incoming : fresh.length + count Member.faulty fresh < installed + need)
    (checks : ∀ s ∈ fresh, s.left = true → s.right = true → s.faulty = false →
      ∀ a, now k = some a → a = y) : x = y := by
  have seen := exported old q e k x cut signed reported outgoing copy
  obtain ⟨s,h,l,r,t⟩ := enoughOverlap fresh installed need ready asked incoming
  exact checks s h l r t x (survives p k x seen)

-- Minimum export or installation coverage for this overlap argument.
def required (n faults quorum : Nat) := n + faults + 1 - quorum

theorem coverageIff (n faults quorum seen : Nat) :
    required n faults quorum ≤ seen ↔ n + faults < quorum + seen := by
  unfold required
  omega

theorem feasibleIff (n faults quorum : Nat) :
    required n faults quorum ≤ n ↔ faults < quorum := by
  rw [coverageIff]
  omega

-- Copying every entry that existed before a final write does not suffice.
theorem staleCut :
    ∃ snap old fresh : Ledger, Includes fresh snap ∧ Path snap old ∧
      old 7 = some 1 ∧ fresh 7 = some 2 := by
  let empty : Ledger := fun _ => none
  let put (v : Nat) : Ledger := fun i => if i = 7 then some v else none
  refine ⟨empty,put 1,put 2,?_,?_,rfl,rfl⟩
  · intro k a h
    contradiction
  · exact Path.record (batch := [(7,1)]) (.start empty) (by simp [reserve,empty,put])

end Bitaid.Handoff
