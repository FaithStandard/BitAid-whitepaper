import Std

namespace Bitaid.Attendance

def face (fee : Nat) (flagged : Bool) := if flagged then 9*fee else 3*fee

-- One stable entry stake. Replay supplies a unique assignment ID for
-- each (case, attempt, round, seat, replacement) and orders all events.
inductive Status where
  | reserved
  | billed
  | closed
  deriving DecidableEq

structure Book where
  used : Nat
  entries : Nat → Option (Nat × Status)

def empty : Book := ⟨0,fun _ => none⟩

def put (b : Book) (id amount : Nat) (s : Status) (used : Nat) : Book :=
  ⟨used,fun j => if j = id then some (amount,s) else b.entries j⟩

inductive Event where
  | assign (id amount : Nat)
  | bill (id : Nat)
  | release (id : Nat)

def step (bond : Nat) (b : Book) : Event → Book
  | .assign i a =>
    if b.entries i = none ∧ b.used + a ≤ bond / 10 then
      put b i a .reserved (b.used+a) else b
  | .bill i =>
    match b.entries i with
    | some (a,.reserved) => put b i a .billed b.used
    | _ => b
  | .release i =>
    match b.entries i with
    | some (a,.reserved) | some (a,.billed) => put b i a .closed (b.used-a)
    | _ => b

theorem limit (bond : Nat) (b : Book) (e : Event) (ok : b.used ≤ bond/10) :
    (step bond b e).used ≤ bond/10 := by
  cases e <;> simp only [step] <;> split <;> first | exact ok | (simp only [put]; omega)

theorem allEvents (bond : Nat) (xs : List Event) :
    10 * (xs.foldl (step bond) empty).used ≤ bond := by
  have inv (b : Book) (ok : b.used ≤ bond/10) :
      (xs.foldl (step bond) b).used ≤ bond/10 := by
    induction xs generalizing b with
    | nil => exact ok
    | cons e es ih => exact ih _ (limit bond b e ok)
  have := inv empty (Nat.zero_le _)
  omega

theorem conversion (bond i : Nat) (b : Book) :
    (step bond b (.bill i)).used = b.used := by
  simp only [step]
  split <;> rfl

theorem releaseOnce (bond i : Nat) (b : Book) :
    step bond (step bond b (.release i)) (.release i) = step bond b (.release i) := by
  simp only [step]
  split <;> simp_all [put] <;> split <;> simp_all

theorem feeThreshold (bond used fee : Nat) (flagged : Bool) :
    used + face fee flagged ≤ bond / 10 ↔
      10*used + (if flagged then 90*fee else 30*fee) ≤ bond := by
  cases flagged <;> simp [face] <;> omega

-- 100 F of backing leaves 10 F of room. 9 F in an earlier attempt
-- and 3 F in another cannot both fit. Closing the first frees capacity.
def usedAfter (xs : List Event) := (xs.foldl (step 100) empty).used

theorem twoAttempts :
    usedAfter [.assign 0 9,.bill 0,.assign 1 3] = 9 ∧
    usedAfter [.assign 0 9,.bill 0,.release 0,.assign 1 3] = 3 := by decide

structure Payment where
  height : Nat
  sats : Nat

def accepted (start cost : Nat) (p : Payment) :=
  decide (start ≤ p.height ∧ p.height ≤ start+144 ∧ cost ≤ p.sats)

def paid (start cost : Nat) (ps : List Payment) :=
  ps.any (accepted start cost)

-- The anchored order is fixed, including ties. Ignore relay dust.
def splitFunds (start cost : Nat) : List Payment → Nat × Nat
  | [] => (0,0)
  | p::ps =>
    if accepted start cost p then (cost,p.sats-cost + (ps.map Payment.sats).sum)
    else let rest := splitFunds start cost ps
         (rest.1, p.sats + rest.2)

theorem onePayment (start cost : Nat) (ps : List Payment) :
    (splitFunds start cost ps).1 = (if paid start cost ps then cost else 0) ∧
    (splitFunds start cost ps).1 + (splitFunds start cost ps).2 =
      (ps.map Payment.sats).sum := by
  induction ps with
  | nil => simp [splitFunds,paid]
  | cons p ps ih =>
    cases ok : accepted start cost p
    · simp [splitFunds,paid,ok] at ih ⊢
      omega
    · have h := ok
      simp [accepted] at h
      simp [splitFunds,paid,ok]
      omega

def seize (start depth tip cost : Nat) (ps : List Payment) :=
  if start+144+depth < tip ∧ paid start cost ps = false then cost else 0

theorem noDoubleCollection (start depth tip cost : Nat) (ps : List Payment) :
    (splitFunds start cost ps).1 + seize start depth tip cost ps ≤ cost := by
  rw [(onePayment start cost ps).1]
  cases h : paid start cost ps <;> simp [seize,h] <;> split <;> omega

-- Late additions cannot turn a buried unpaid bill into a paid bill.
-- A previously omitted on-time payment violates this premise.
theorem afterDeadline (start cost : Nat) (ps later : List Payment)
    (late : ∀ p ∈ later, start+144 < p.height) :
    paid start cost (ps ++ later) = paid start cost ps := by
  have none : later.any (accepted start cost) = false := by
    induction later with
    | nil => rfl
    | cons p tail ih =>
      have h := late p (by simp)
      have no : accepted start cost p = false := by
        simp [accepted,Nat.not_le.mpr h]
      have rest := ih (fun q mem => late q (by simp [mem]))
      simp [no,rest]
  simp [paid,none]

theorem finalBill (start depth tip cost : Nat) (ps : List Payment)
    (buried : start+144+depth < tip) :
    (splitFunds start cost ps).1 + seize start depth tip cost ps = cost := by
  rw [(onePayment start cost ps).1]
  cases h : paid start cost ps <;> simp [seize,h,buried]

end Bitaid.Attendance
