import Portfolio

namespace Bitaid.Priority
open Coverage Portfolio

-- Separate incidents with distinct dedicated insurer inputs, plus
-- ONE common input. The dedicated insurer layer cannot be
-- drawn by any later row. Personal bonds are outside this comparison.
structure Row where
  need : Nat
  dedicated : Nat
  shared : Nat

def amount (r : Row) (live : Bool) :=
  min r.need (r.dedicated + if live then r.shared else 0)

def next (r : Row) (first live : Bool) :=
  live && !(decide (0 < r.shared) && decide ((if first then r.dedicated else 0) < r.need))

-- Each row's flag selects its precommitted priority, true for dedicated
-- first. A shared input is gone after its first positive use.
def run (prefer live : Bool) : List (Row × Bool) → List Nat
  | [] => []
  | (r,p)::rs => amount r live :: run prefer (next r (prefer || p) live) rs

def dominates : List Nat → List Nat → Prop
  | [], [] => True
  | x::xs, y::ys => y ≤ x ∧ dominates xs ys
  | _, _ => False

theorem monotone (xs : List (Row × Bool)) (a b : Bool) (more : b = true → a = true) :
    dominates (run true a xs) (run false b xs) := by
  induction xs generalizing a b with
  | nil => trivial
  | cons x xs ih =>
    obtain ⟨r,p⟩ := x
    simp only [run,dominates]
    constructor
    · cases a <;> cases b <;> simp [amount] at * <;> omega
    · apply ih
      cases a <;> cases b <;> cases p <;> simp [next] at * <;> omega

theorem allClients (xs : List (Row × Bool)) :
    dominates (run true true xs) (run false true xs) :=
  monotone xs true true (fun h => h)

theorem sumBound (xs ys : List Nat) (h : dominates xs ys) : ys.sum ≤ xs.sum := by
  induction xs generalizing ys with
  | nil => cases ys <;> simp [dominates] at *
  | cons x xs ih =>
    cases ys with
    | nil => contradiction
    | cons y ys =>
      exact Nat.add_le_add h.1 (ih ys h.2)

-- Per-step projection to the §4 planner. Effective authorized amounts
-- already incorporate min(face, share, authorization). Keys 0 and 1
-- denote this row's dedicated input and the common input respectively.
def layers (r : Row) (first : Bool) : List Layer :=
  let d : Layer := ⟨0,.deeper,r.dedicated,r.dedicated,r.dedicated,0⟩
  let s : Layer := ⟨1,.deeper,r.shared,r.shared,r.shared,0⟩
  if first then [d,s] else [s,d]

def view (live : Bool) : View := fun k =>
  if k = 1 ∧ live = false then .spent else .live

theorem sameAmount (r : Row) (p l : Bool) :
    funded (plan .liability (view l) r.need (layers r p)) = amount r l := by
  have unique : ((layers r p).map Layer.op).Nodup := by cases p <;> simp [layers]
  rw [fullFunding _ _ _ _ unique]
  cases p <;> cases l <;> simp [layers,view,amount,available,limit] <;> omega

theorem sameRetirement (r : Row) (p l : Bool) :
    (after (view l) ⟨r.need,layers r p⟩ 1 = .live) ↔ next r p l = true := by
  cases p <;> cases l <;>
    simp [after, keys, draw, plan, layers, view, available, limit, mark, next]
  all_goals (repeat' split) <;> simp <;> omega

-- When the same customer's dedicated input is still needed for
-- a second incident, the per-row exclusivity hypothesis can fail.
def firstIncident (dFirst : Bool) : Incident := ⟨2,layers ⟨2,8,2⟩ dFirst⟩
def laterIncident : Incident := ⟨8,[⟨0,.deeper,8,8,8,0⟩]⟩

theorem repeatedCustomer :
    payments (view true) [firstIncident true,laterIncident] = [2,0] ∧
    payments (view true) [firstIncident false,laterIncident] = [2,8] := by decide

end Bitaid.Priority
