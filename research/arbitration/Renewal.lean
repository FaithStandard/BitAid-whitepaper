import Coverage

namespace Bitaid.Renewal
open Coverage

-- A lineage of one shared liability output on one canonical history.
-- Version numbers stand for distinct validated outpoints. No fork,
-- fees, split outputs, withdrawals or new external money in this model.
structure Pool where
  generation : Nat
  value : Nat
  paid : Nat
  auth : Nat → Nat
  pend : Option (Nat × Nat)

def initial (value : Nat) : Pool := ⟨0,value,0,fun _ => 0,none⟩

def ready (s : Pool) (client : Nat) :=
  if s.pend.isSome then 0 else min s.value (s.auth client)

inductive Event where
  | authorize (version client cap : Nat)
  | reserve (version caseId client amount : Nat)
  | confirm (version caseId : Nat)

-- Independent spendability, share and scope checks are upstream.
-- A pending payment suspends the whole input, even for other clients.
def step (s : Pool) : Event → Pool
  | .authorize v i cap =>
    if v = s.generation ∧ s.pend = none then
      {s with auth := fun j => if i = j then cap else s.auth j}
    else s
  | .reserve v k i amount =>
    if v = s.generation ∧ 0 < amount ∧ amount ≤ ready s i then
      {s with pend := some (k,amount)}
    else s
  | .confirm v k =>
    match s.pend with
    | none => s
    | some (j,x) =>
      if v = s.generation ∧ k = j then
        ⟨s.generation+1,s.value-x,s.paid+x,fun _ => 0,none⟩
      else s

def sound (start : Nat) (s : Pool) :=
  s.value + s.paid = start ∧ ∀ k x, s.pend = some (k,x) → 0 < x ∧ x ≤ s.value

theorem frozen (s : Pool) (k x i : Nat) (h : s.pend = some (k,x)) :
    ready s i = 0 := by simp [ready,h]

theorem exclusive (s : Pool) (k x v j i a : Nat) (h : s.pend = some (k,x)) :
    step s (.reserve v j i a) = s := by
  simp only [step,frozen s k x i h]
  split <;> first | rfl | omega

theorem preserve (start : Nat) (s : Pool) (e : Event) (ok : sound start s) :
    sound start (step s e) := by
  cases e with
  | authorize =>
    simp only [step]
    split <;> exact ok
  | reserve v k i a =>
    simp only [step]
    split
    · rename_i h
      have bound : ready s i ≤ s.value := by unfold ready; split <;> omega
      refine ⟨ok.1,?_⟩
      intro j x eq
      cases eq
      exact ⟨h.2.1,Nat.le_trans h.2.2 bound⟩
    · exact ok
  | confirm v k =>
    simp only [step]
    cases h : s.pend with
    | none => exact ok
    | some pair =>
      obtain ⟨j,x⟩ := pair
      have due := ok.2 j x h
      have sum := ok.1
      simp only
      split
      · simp [sound]; omega
      · exact ok

theorem allHistories (start : Nat) (xs : List Event) :
    sound start (xs.foldl step (initial start)) := by
  have inv (s : Pool) (h : sound start s) : sound start (xs.foldl step s) := by
    induction xs generalizing s with
    | nil => exact h
    | cons e es ih => exact ih _ (preserve start s e h)
  exact inv _ (by simp [sound,initial])

theorem reset (s : Pool) (k x i : Nat) (h : s.pend = some (k,x)) :
    let t := step s (.confirm s.generation k)
    t.generation = s.generation+1 ∧ t.value = s.value-x ∧ ready t i = 0 := by
  simp [step,h,ready]

theorem stale (s : Pool) (v k i a : Nat) (old : v < s.generation) :
    step s (.authorize v i a) = s ∧ step s (.reserve v k i a) = s ∧
    step s (.confirm v k) = s := by
  have ne := Nat.ne_of_lt old
  simp [step,ne]
  split <;> simp

theorem forward (s : Pool) (e : Event) : s.generation ≤ (step s e).generation := by
  cases e <;> simp only [step] <;> split <;> first | exact Nat.le_refl _ | simp | (split <;> simp)

theorem renewed (s : Pool) (k x i cap : Nat) (h : s.pend = some (k,x)) :
    let t := step s (.confirm s.generation k)
    let u := step t (.authorize t.generation i cap)
    ready u i = min (s.value-x) cap ∧ ∀ j, i ≠ j → ready u j = 0 := by
  simp [step,h,ready]
  intro j ne
  simp [ne]

-- Link the dynamic state to the §4 planner. No disciplinary authority
-- is granted by a liability renewal.
def layer (s : Pool) (i : Nat) : Layer :=
  ⟨s.generation,.deeper,s.value,s.auth i,s.auth i,0⟩

def view (s : Pool) : View := fun k =>
  if k ≠ s.generation then .spent else if s.pend.isSome then .pending else .live

theorem quote (s : Pool) (i : Nat) :
    available (view s) .liability (layer s i) = ready s i ∧
    available (view s) .discipline (layer s i) = 0 := by
  cases h : s.pend <;> simp [available,view,layer,limit,ready,h] <;> omega

-- After a previous confirmed payment the common pool has 8 left.
-- The next claim of 2 at time a has an independent backup of 2.
-- The last claim of 6 at b has none. Renewal follows each shared
-- spend after a fixed delay. Time units represent settlement epochs.
def lastPayment (a b delay : Nat) (dedicatedFirst : Bool) :=
  let renewedAt := if !dedicatedFirst && decide (delay ≤ a) then a+delay else delay
  if renewedAt ≤ b then 6 else 0

theorem timingWindow (a b delay : Nat) :
    lastPayment a b delay false = 6 ↔
      a+delay ≤ b ∨ (a < delay ∧ delay ≤ b) := by
  simp [lastPayment]
  split <;> omega

theorem timingExample :
    lastPayment 3 4 2 false = 0 ∧ lastPayment 3 4 4 false = 6 ∧
    lastPayment 3 4 2 true = 6 := by decide

end Bitaid.Renewal
