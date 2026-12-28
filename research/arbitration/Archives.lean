import Deposit

/- Merged #84 §3.6. Two uploads suffice to test the joint requirement.
   One element per distinct slot. Each candidate's flags refer to valid,
   timely proofs. Slot counts are distinct, not per-candidate counts. -/
namespace Bitaid.Archives

structure Proof where
  log : Bool
  a : Bool
  b : Bool
  deriving DecidableEq

structure Slot where
  primary : Proof
  backup : Proof

def anyProof (s : Slot) (f : Proof → Bool) : Bool :=
  (s.primary.log && f s.primary) || (s.backup.log && f s.backup)

def answers (s : Slot) := anyProof s (fun _ => true)

def needed (xs : List Slot) (q : Proof → Bool) : Bool :=
  let n := xs.countP answers
  decide (0 < n ∧ n ≤ 2 * xs.countP (fun s => anyProof s q))

def qualifies (xs : List Slot) (p : Proof) : Bool :=
  p.log && (!needed xs Proof.a || p.a) && (!needed xs Proof.b || p.b)

def winner (xs : List Slot) (s : Slot) : Option Proof :=
  if qualifies xs s.primary then some s.primary
  else if qualifies xs s.backup then some s.backup else none

theorem selectedMeetsRequirements (xs : List Slot) (s : Slot) (p : Proof)
    (h : winner xs s = some p) :
    p.log = true ∧ (needed xs Proof.a = true → p.a = true) ∧
      (needed xs Proof.b = true → p.b = true) := by
  have good : qualifies xs p = true := by
    unfold winner at h
    split at h
    · cases h; assumption
    · split at h
      · cases h; assumption
      · contradiction
  simp [qualifies] at good
  grind

theorem halfRequired (xs : List Slot) (q : Proof → Bool)
    (n : 0 < xs.countP answers)
    (tie : xs.countP answers = 2 * xs.countP (fun s => anyProof s q)) :
    needed xs q = true := by
  simp only [needed, decide_eq_true_eq]
  omega

def empty : Proof := ⟨false,false,false⟩
def onlyA : Slot := ⟨⟨true,true,false⟩,empty⟩
def onlyB : Slot := ⟨⟨true,false,true⟩,empty⟩
def disjoint : List Slot := List.replicate 10 onlyA ++ List.replicate 10 onlyB

-- A first proof window can show ten distinct shards of each upload and
-- still select zero hosts. A redraw can help, but cannot ensure success.
theorem distinctQuorums :
    disjoint.countP answers = 20 ∧
    disjoint.countP (fun s => anyProof s Proof.a) = 10 ∧
    disjoint.countP (fun s => anyProof s Proof.b) = 10 ∧
    needed disjoint Proof.a = true ∧ needed disjoint Proof.b = true ∧
    disjoint.countP (fun s => (winner disjoint s).isSome) = 0 := by decide

-- A proof at time t and current availability are different claims.
-- Past proof entries persist. Current serving capacity may change.
structure RecordAt where
  proven : Nat
  serving : Nat

def durable (p : RecordAt → Bool → Prop) : Prop :=
  (∀ l x y, p l x ↔ p l y) ∧ (∀ l m x, p l x → l.proven ≤ m.proven → p m x)

theorem historicalProof : durable (fun r _ => 10 ≤ r.proven) :=
  ⟨fun _ _ _ => Iff.rfl, fun _ _ _ h g => Nat.le_trans h g⟩

theorem availabilityNeedsMonitoring : ¬ durable (fun r _ => 10 ≤ r.serving) := by
  intro h
  have bad : 10 ≤ 9 := h.2
    ⟨10,10⟩ ⟨10,9⟩ false (Nat.le_refl _) (Nat.le_refl _)
  omega

-- Count only assigned shards of one upload at the target horizon.
-- The caller supplies one Boolean per distinct slot for the proof, winner
-- and term checks, after all draws. Positive pay is independently required.
open Deposit

def contracts (left : Nat) (cap : Nat → Nat) (qualified : Nat → Bool) :=
  total (fun i => if qualified i && decide (0 < award (budget left i) (cap i))
    then 1 else 0) 20

theorem contractCost (left : Nat) (cap : Nat → Nat) (qualified : Nat → Bool) (n : Nat) :
    330 * total (fun i => if qualified i && decide (0 < award (budget left i) (cap i))
      then 1 else 0) n ≤ total (budget left) n := by
  induction n with
  | zero => simp [total]
  | succ n ih =>
    have h := limits (budget left n) (cap n)
    rw [total, total, Nat.mul_add]
    split
    · rename_i cond
      simp at cond
      omega
    · omega

theorem minimumFunding (left : Nat) (cap : Nat → Nat) (qualified : Nat → Bool)
    (h : 10 ≤ contracts left cap qualified) : 3300 ≤ left := by
  apply Classical.byContradiction
  intro bad
  have fewer : slots left < 10 := by unfold slots; omega
  have bound (n : Nat) : total (fun i =>
      if qualified i && decide (0 < award (budget left i) (cap i))
      then 1 else 0) n ≤ min n (slots left) := by
    induction n with
    | zero => simp [total]
    | succ n ih =>
      rw [total]
      split
      · rename_i cond
        simp at cond
        have := (limits (budget left n) (cap n)).1
        by_cases k : n < slots left
        · omega
        · have zero : budget left n = 0 := by simp [budget, k]
          omega
      · omega
  unfold contracts at h
  have := bound 20
  omega

end Bitaid.Archives
