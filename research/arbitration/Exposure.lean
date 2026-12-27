import Relock

namespace Bitaid.Capital
open Relock

-- Each item is one distinct seat obligation after the judgment is final.
-- No ranking of creditors is inferred. Any priority-ordered list works.
structure Claim where
  directed : Nat
  unit : Nat
  request : Nat
  locked : Bool

def valid (c : Claim) := 2*c.directed ≤ c.unit ∧ c.request ≤ c.unit
def personal (c : Claim) := if c.locked then c.request else 0
def recourse (c : Claim) := if c.locked then 0 else c.request

def volume (xs : List Claim) (f : Claim → Nat) := (xs.map f).sum

theorem dedicated (xs : List Claim) (sized : ∀ c ∈ xs, valid c) :
    2 * volume xs Claim.directed ≤ volume xs Claim.unit := by
  induction xs with
  | nil => simp [volume]
  | cons c cs ih =>
    have first := (sized c (by simp)).1
    have rest := ih (fun x h => sized x (by simp [h]))
    simp [volume] at rest ⊢
    omega

-- This is a ceiling for one pool of still-collectible entry capital.
-- Recourse demands must already reflect the case-specific award policy.
def collect : Nat → List Claim → Nat
  | _, [] => 0
  | pool, c::cs =>
    let used := min pool (recourse c)
    personal c + used + collect (pool-used) cs

theorem exactCollection (pool : Nat) (xs : List Claim) :
    collect pool xs = volume xs personal + min pool (volume xs recourse) := by
  induction xs generalizing pool with
  | nil => simp [collect,volume]
  | cons c cs ih =>
    simp only [collect,ih,volume,List.map_cons,List.sum_cons]
    omega

theorem shortfall (pool : Nat) (xs : List Claim) :
    volume xs Claim.request - collect pool xs = volume xs recourse - pool := by
  have split : volume xs Claim.request = volume xs personal + volume xs recourse := by
    induction xs with
    | nil => simp [volume]
    | cons c cs ih =>
      have one : c.request = personal c + recourse c := by
        cases h : c.locked <;> simp [personal,recourse,h]
      simp [volume] at ih ⊢
      omega
  rw [exactCollection]
  omega

theorem continuity {start : Output} {s : State} (h : Reach start s) (xs : List Claim) :
    collect (active s).value xs = collect start.value xs := by
  rw [(noInflation h).1]

-- Two released units can have met the seating rule and still face a
-- shortfall later. Amounts are abstract, with collection costs omitted.
theorem timing :
    let a : Claim := ⟨10,20,20,false⟩
    let b : Claim := ⟨10,20,20,true⟩
    valid a ∧ valid b ∧ collect 25 [a,a] = 25 ∧ collect 25 [b,a] = 40 := by
  simp [valid,collect,personal,recourse]

end Bitaid.Capital
