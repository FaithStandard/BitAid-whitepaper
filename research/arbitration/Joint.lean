import Missing

namespace Bitaid.Joint
open Missing

-- f and p are cumulative challenger counts including earlier rounds.
-- n is the cumulative scheduled denominator. The candidates are fixed.
theorem eqDec (a b : Prop) [Decidable a] [Decidable b] :
    decide a = decide b ↔ (a ↔ b) := by
  by_cases ha : a <;> by_cases hb : b <;> simp [ha,hb]

def gate (n f p : Nat) := decide (n ≤ 2*f ∨ n ≤ 2*p)

def finalBits (n f p : Nat) : Bool × Bool × Bool :=
  (decide (2*n ≤ 3*f), decide (2*n ≤ 3*p), decide (24 ≤ f ∧ 4*n ≤ 5*f))

-- Extra support for fault and pay may be correlated. We do not assume
-- that any valid ballot can support both challengers simultaneously.
def Stable {α : Type} (out : Nat → Nat → α) (possible : Nat → Nat → Prop) :=
  ∀ i j, possible i j → out i j = out 0 0

def Checks {α : Type} (out : Nat → Nat → α) (u v : Nat) :=
  out u 0 = out 0 0 ∧ out 0 v = out 0 0

theorem gateSafe (n f p u v : Nat) (possible : Nat → Nat → Prop)
    (bounds : ∀ i j, possible i j → i ≤ u ∧ j ≤ v)
    (ok : Checks (fun i j => gate n (f+i) (p+j)) u v) :
    Stable (fun i j => gate n (f+i) (p+j)) possible := by
  intro i j h
  have := bounds i j h
  simp only [Checks, gate, eqDec] at ok
  simp only [gate, eqDec]
  omega

theorem finalSafe (n f p u v : Nat) (possible : Nat → Nat → Prop)
    (bounds : ∀ i j, possible i j → i ≤ u ∧ j ≤ v)
    (ok : Checks (fun i j => finalBits n (f+i) (p+j)) u v) :
    Stable (fun i j => finalBits n (f+i) (p+j)) possible := by
  intro i j h
  have := bounds i j h
  simp only [Checks, finalBits, Prod.mk.injEq, eqDec] at ok
  simp only [finalBits, Prod.mk.injEq, eqDec]
  all_goals omega

-- Exact when each maximum is achievable, even if the other count is
-- then nonzero. The baseline must also be achievable for it to be a
-- reference completion (e.g. everyone missing upholds).
structure Envelope (possible : Nat → Nat → Prop) (u v : Nat) : Prop where
  baseline : possible 0 0
  bounds : ∀ i j, possible i j → i ≤ u ∧ j ≤ v
  fault : ∃ j, possible u j
  pay : ∃ i, possible i v

theorem gateExact (n f p u v : Nat) (possible : Nat → Nat → Prop)
    (e : Envelope possible u v) :
    Stable (fun i j => gate n (f+i) (p+j)) possible ↔
      Checks (fun i j => gate n (f+i) (p+j)) u v := by
  refine ⟨?_, gateSafe _ _ _ _ _ _ e.bounds⟩
  intro h
  obtain ⟨j,hj⟩ := e.fault
  obtain ⟨i,hi⟩ := e.pay
  have a := h _ _ hj
  have b := h _ _ hi
  simp only [gate, Checks, eqDec] at a b ⊢
  omega

theorem finalExact (n f p u v : Nat) (possible : Nat → Nat → Prop)
    (e : Envelope possible u v) :
    Stable (fun i j => finalBits n (f+i) (p+j)) possible ↔
      Checks (fun i j => finalBits n (f+i) (p+j)) u v := by
  refine ⟨?_, finalSafe _ _ _ _ _ _ e.bounds⟩
  intro h
  obtain ⟨j,hj⟩ := e.fault
  obtain ⟨i,hi⟩ := e.pay
  have a := h _ _ hj
  have b := h _ _ hi
  simp only [finalBits, Checks, Prod.mk.injEq, eqDec] at a b ⊢
  exact ⟨⟨a.1, trivial, a.2.2⟩, ⟨trivial, b.2.1, trivial⟩⟩

-- A closed first round need not fix the names of losing alternatives.
def closed (n : Nat) (f p : Counts) : Prop :=
  ∀ k, k ≠ 0 → 2*f k < n ∧ 2*p k < n

theorem closedSafe (n m : Nat) (f p ft pt : Counts)
    (low : ∀ k, k ≠ 0 → 2*(f k+m) < n ∧ 2*(p k+m) < n)
    (bound : ∀ k, ft k ≤ f k+m ∧ pt k ≤ p k+m) : closed n ft pt := by
  intro k hk
  have := low k hk
  have := bound k
  omega

-- If the first round advances, preserve BOTH challengers. This covers
-- two positive IDs. A question with no alternative needs a separate
-- check that no admissible missing vote could introduce one.
theorem advanceSafe (n m a b : Nat) (f p ft pt : Counts)
    (fa : robust f a m) (pb : robust p b m)
    (pass : gate n (f a) (p b) = true)
    (bf : ∀ k, f k ≤ ft k ∧ ft k ≤ f k + m)
    (bp : ∀ k, p k ≤ pt k ∧ pt k ≤ p k + m) :
    leader ft a ∧ leader pt b ∧ gate n (ft a) (pt b) = true := by
  refine ⟨sufficient fa bf, sufficient pb bp, ?_⟩
  have := bf a
  have := bp b
  simp [gate] at pass ⊢
  omega

-- Coordinate with no challenger. Zero means no alternative.
def absent (c : Counts) := ∀ k, k ≠ 0 → c k = 0

theorem staysAbsent (c : Counts) (admissible : Counts → Prop)
    (none : absent c) (keep : ∀ t, admissible t → ∀ k, k ≠ 0 → t k ≤ c k) :
    ∀ t, admissible t → absent t := by
  intro t ht k hk
  have h := keep t ht k hk
  rw [none k hk] at h
  omega

theorem newDissentMatters (c : Counts) (admissible : Counts → Prop)
    (base : admissible c) (none : absent c)
    (fresh : ∃ t k, admissible t ∧ k ≠ 0 ∧ 0 < t k) :
    ∃ t u, admissible t ∧ admissible u ∧ absent t ∧ ¬ absent u := by
  obtain ⟨u,k,h,ne,pos⟩ := fresh
  exact ⟨c,u,base,h,none,fun bad => Nat.ne_of_gt pos (bad k ne)⟩

end Bitaid.Joint
