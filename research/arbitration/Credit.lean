-- Exploratory only. The declared financing proposal is outside the specification.
import Std

namespace Bitaid.Credit

-- Single network, confirmed canonical history. Evidence, role bindings,
-- loan terms and output identities must be validated before this layer.
structure Account where
  drawn : Nat
  principal : Nat
  charges : Nat
  deriving DecidableEq, Repr

structure Book where
  loan : Nat → Option Account
  used : Nat → Bool
  allocated : Nat → Nat
  advanced : Nat
  repaid : Nat
  outstanding : Nat

def empty : Book := ⟨fun _ => none, fun _ => false, fun _ => 0, 0, 0, 0⟩

inductive Event where
  | activate (id output amount charges : Nat)
  | pay (id receipt principal charges : Nat)
  | collateralMove

-- No splitting a payment receipt between loans in this first model.
-- The output cap is the original allocation limit, not reusable credit.
-- Moving or spending collateral does not change recorded principal.
def step (cap : Nat → Nat) (b : Book) : Event → Book
  | .activate i o a c =>
    if b.loan i = none ∧ 0 < a ∧ b.allocated o + a ≤ cap o then
      { b with
        loan := fun j => if j = i then some ⟨a,a,c⟩ else b.loan j
        allocated := fun j => if j = o then b.allocated o + a else b.allocated j
        advanced := b.advanced + a
        outstanding := b.outstanding + a }
    else b
  | .pay i r p c =>
    match b.loan i with
    | none => b
    | some x =>
      if b.used r = false ∧ 0 < p+c ∧ p ≤ x.principal ∧ c ≤ x.charges then
        { b with
          loan := fun j => if j = i then some ⟨x.drawn,x.principal-p,x.charges-c⟩ else b.loan j
          used := fun j => if j = r then true else b.used j
          repaid := b.repaid + p
          outstanding := b.outstanding - p }
      else b
  | .collateralMove => b

-- The aggregate is checked against every sufficiently large prefix of IDs.
def balance (b : Book) (i : Nat) := ((b.loan i).map Account.principal).getD 0

variable (cap : Nat → Nat)

theorem allocation (b : Book) (e : Event) (o : Nat) (ok : b.allocated o ≤ cap o) :
    (step cap b e).allocated o ≤ cap o := by
  cases e with
  | activate i k a c =>
    simp only [step]
    split
    · by_cases eq : o = k
      · subst o; simp_all
      · simpa [eq] using ok
    · exact ok
  | pay => simp only [step]; split <;> first | exact ok | (split <;> exact ok)
  | collateralMove => exact ok

theorem limit (xs : List Event) (o : Nat) :
    (xs.foldl (step cap) empty).allocated o ≤ cap o := by
  have inv (b : Book) (h : b.allocated o ≤ cap o) :
      (xs.foldl (step cap) b).allocated o ≤ cap o := by
    induction xs generalizing b with
    | nil => exact h
    | cons e es ih => exact ih _ (allocation cap b e o h)
  exact inv empty (Nat.zero_le _)

theorem receiptPersists (b : Book) (e : Event) (r : Nat) (h : b.used r = true) :
    (step cap b e).used r = true := by
  cases e with
  | activate => simp only [step]; split <;> exact h
  | collateralMove => exact h
  | pay =>
    simp only [step]
    split
    · exact h
    · split
      · simp [h]
      · exact h

theorem noReuse (b : Book) (i r p c : Nat) (h : b.used r = true) :
    step cap b (.pay i r p c) = b := by
  simp only [step]
  split <;> simp [h]

theorem noReactivation (b : Book) (i o a c : Nat) (x : Account)
    (h : b.loan i = some x) : step cap b (.activate i o a c) = b := by
  simp [step,h]

theorem recorded (b : Book) (i : Nat) (x : Account) (h : b.loan i = some x) (e : Event) :
    ∃ y, (step cap b e).loan i = some y ∧ y.drawn = x.drawn ∧
      y.principal ≤ x.principal ∧ y.charges ≤ x.charges := by
  cases e with
  | collateralMove => exact ⟨x,h,rfl,Nat.le_refl _,Nat.le_refl _⟩
  | activate j o a c =>
    by_cases same : i = j
    · subst j; simp [step,h]
    · simp only [step]; split <;> simp [same,h]
  | pay j r p c =>
    by_cases same : i = j
    · subst j; simp only [step,h]; split <;> simp [h]
    · simp only [step]
      split
      · simp [h]
      · split <;> simp [same,h]

theorem feesOnly (b : Book) (i r c : Nat) :
    (step cap b (.pay i r 0 c)).outstanding = b.outstanding := by
  simp only [step]
  split
  · rfl
  · split <;> rfl

theorem move (b : Book) : step cap b .collateralMove = b := rfl

end Bitaid.Credit
