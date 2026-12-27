import Exposure

namespace Bitaid.Recovery
open Capital

-- Input is a canonical, ordered list of already buried checkpoints.
-- The callback gives the number actually free at the delayed draw.
def pick (free : Nat → Nat) (need delay : Nat) : List Nat → Option Nat
  | [] => none
  | h::hs => if need ≤ free (h + delay) then some (h + delay)
             else pick free need delay hs

variable (free : Nat → Nat) (need delay : Nat)

theorem waiting (xs : List Nat) :
    pick free need delay xs = none ↔ ∀ h ∈ xs, free (h+delay) < need := by
  induction xs with
  | nil => simp [pick]
  | cons h hs ih =>
    by_cases ok : need ≤ free (h+delay)
    · simp [pick,ok,Nat.not_lt.mpr ok]
    · simp [pick,ok,ih,Nat.lt_of_not_ge ok]

theorem selected (xs : List Nat) (d : Nat) (hit : pick free need delay xs = some d) :
    need ≤ free d ∧ ∃ before after h, xs = before ++ h::after ∧
      d = h+delay ∧ ∀ x ∈ before, free (x+delay) < need := by
  induction xs with
  | nil => contradiction
  | cons h hs ih =>
    rw [pick] at hit
    split at hit
    · rename_i ok
      cases hit
      exact ⟨ok,[],hs,h,rfl,rfl,by simp⟩
    · rename_i no
      obtain ⟨ok,b,a,x,rfl,eq,short⟩ := ih hit
      refine ⟨ok,h::b,a,x,rfl,eq,?_⟩
      intro y mem
      rcases List.mem_cons.mp mem with rfl | m
      · exact Nat.lt_of_not_ge no
      · exact short y m

theorem appendStable (xs ys : List Nat) (d : Nat)
    (hit : pick free need delay xs = some d) :
    pick free need delay (xs ++ ys) = some d := by
  induction xs with
  | nil => contradiction
  | cons h hs ih =>
    simp only [List.cons_append,pick] at hit ⊢
    by_cases ok : need ≤ free (h+delay)
    · rw [if_pos ok] at hit ⊢
      exact hit
    · rw [if_neg ok] at hit ⊢
      exact ih hit

theorem eventual (xs : List Nat) (h : Nat) (mem : h ∈ xs)
    (room : need ≤ free (h+delay)) : ∃ d, pick free need delay xs = some d := by
  cases eq : pick free need delay xs with
  | none => exact False.elim (Nat.not_lt.mpr room ((waiting free need delay xs).mp eq h mem))
  | some d => exact ⟨d,rfl⟩

theorem delayAlone (xs : List Nat) (positive : 0 < need) :
    pick (fun _ => 0) need delay xs = none :=
  (waiting _ _ _ _).mpr (fun _ _ => positive)

-- One panel after voting opens. Count only new valid votes for
-- previously empty slots. A replacement gets a slot, never a new seat.
def remaining (missing : Nat) : List Nat → Nat
  | [] => missing
  | n::rest => remaining (missing-n) rest

theorem exactRemaining (m : Nat) (rounds : List Nat) :
    remaining m rounds = m - rounds.sum := by
  induction rounds generalizing m with
  | nil => simp [remaining]
  | cons n rest ih =>
    rw [remaining,ih,List.sum_cons]
    omega

theorem enoughService (m : Nat) (rounds : List Nat)
    (nonempty : ∀ n ∈ rounds, 0 < n) (enough : m ≤ rounds.length) :
    remaining m rounds = 0 := by
  have bound : rounds.length ≤ rounds.sum := by
    clear enough
    induction rounds with
    | nil => simp
    | cons n rest ih =>
      have := nonempty n (by simp)
      have := ih (fun i h => nonempty i (by simp [h]))
      simp only [List.length_cons,List.sum_cons]
      omega
  rw [exactRemaining]
  omega

-- Random review waiting before seating. For one fixed list of already
-- released claims, collecting after a fall in free entry balance cannot
-- revive the lost capacity. No assumption of ongoing availability.
theorem delayedCollection (earlier later : Nat) (xs : List Claim)
    (loss : later ≤ earlier) : collect later xs ≤ collect earlier xs := by
  rw [exactCollection,exactCollection]
  omega

end Bitaid.Recovery
