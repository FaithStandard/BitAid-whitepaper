import Handoff

namespace Bitaid.Relock
open Collateral Handoff

-- One continuing stake, no intervening withdrawal or adjudicated release.
structure Output where
  id : Nat
  root : Nat
  cold : Nat
  value : Nat
  hold : Nat
  obligations : Ledger

structure Carries (a b : Output) : Prop where
  root : b.root = a.root
  owner : b.cold = a.cold
  value : b.value = a.value
  hold : a.hold ≤ b.hold
  moved : Includes b.obligations a.obligations

theorem same (a : Output) : Carries a a :=
  ⟨rfl,rfl,rfl,Nat.le_refl _,fun _ _ h => h⟩

theorem chain {a b c : Output} (x : Carries a b) (y : Carries b c) :
    Carries a c :=
  ⟨y.root.trans x.root, y.owner.trans x.owner, y.value.trans x.value,
    Nat.le_trans x.hold y.hold, fun k v h => y.moved k v (x.moved k v h)⟩

-- A request is evaluated after replay of its entire block. blocked means
-- an open case, pending review draw, active review or other exclusion.
structure Request where
  height : Nat
  last : Option Nat
  rotation : Bool
  blocked : Bool
  replayed : Bool
  confirmed : Bool

def allow (r : Request) : Prop :=
  r.replayed = true ∧ r.confirmed = true ∧ r.blocked = false ∧
  ∀ last, r.last = some last → r.rotation = true ∨ last + 144 ≤ r.height

theorem rotationOnlyWaivesDelay (r : Request) (ok : allow r) :
    r.replayed = true ∧ r.confirmed = true ∧ r.blocked = false :=
  ⟨ok.1,ok.2.1,ok.2.2.1⟩

theorem waitOrRotate (r : Request) (last : Nat) (ok : allow r)
    (recent : r.last = some last) (early : r.height < last + 144) :
    r.rotation = true := (ok.2.2.2 last recent).resolve_right (by omega)

inductive State where
  | live (a : Output)
  | pending (a b : Output)

def active : State → Output
  | .live a => a
  | .pending a _ => a

-- Counting new commitments is distinct from collecting existing claims.
def accepts : State → Bool
  | .live _ => true
  | .pending _ _ => false

inductive Reach (start : Output) : State → Prop
  | initial : Reach start (.live start)
  | request {a b : Output} (r : Request) :
    Reach start (.live a) → allow r → a.id ≠ b.id → Carries a b →
      Reach start (.pending a b)
  | confirm {a b : Output} :
    Reach start (.pending a b) → Reach start (.live b)

def invariant (start : Output) : State → Prop
  | .live a => Carries start a
  | .pending a b => Carries start a ∧ Carries start b ∧ a.id ≠ b.id

theorem allHops {start : Output} {s : State} (h : Reach start s) :
    invariant start s := by
  induction h with
  | initial => exact same _
  | request _ _ _ diff move ih => exact ⟨ih,chain ih move,diff⟩
  | confirm _ ih => exact ih.2.1

theorem noInflation {start : Output} {s : State} (h : Reach start s) :
    (active s).value = start.value ∧ (active s).root = start.root := by
  have inv := allHops h
  cases s with
  | live a => exact ⟨inv.value,inv.root⟩
  | pending a b => exact ⟨inv.1.value,inv.1.root⟩

theorem bothCopies {start a b : Output} (h : Reach start (.pending a b))
    (k v : Nat) (due : start.obligations k = some v) :
    a.obligations k = some v ∧ b.obligations k = some v ∧
    accepts (.pending a b) = false := by
  have inv := allHops h
  exact ⟨inv.1.moved k v due,inv.2.1.moved k v due,rfl⟩

theorem noDroppedClaim {start a : Output} (h : Reach start (.live a))
    (k v : Nat) (due : start.obligations k = some v) :
    a.obligations k = some v := (allHops h).moved k v due

end Bitaid.Relock
