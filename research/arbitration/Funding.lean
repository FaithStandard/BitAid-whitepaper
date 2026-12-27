import Capacity

namespace Bitaid.Funding

-- Compare cashflows relative to the same seat without forfeiture.
-- The operator puts up equity and borrows principal. Noncontingent
-- costs are identical in the two outcomes. A loss consumes the owner's
-- contribution first. The external contract determines how much of
-- any remaining loss can be collected elsewhere from the operator.
def personalLoss (equity recourse loss : Nat) := min equity loss + min recourse (loss-equity)
def externalLoss (equity recourse loss : Nat) := loss - personalLoss equity recourse loss

theorem allocation (e r loss : Nat) :
    personalLoss e r loss = min loss (e+r) ∧
    personalLoss e r loss + externalLoss e r loss = loss := by
  unfold externalLoss personalLoss
  omega

theorem fullRecourse (e principal r loss : Nat) (owed : principal ≤ r)
    (bound : loss ≤ e+principal) : personalLoss e r loss = loss := by
  rw [(allocation e r loss).1]
  omega

theorem totalSeizure (e principal r : Nat) :
    personalLoss e r (e+principal) = e + min r principal ∧
      externalLoss e r (e+principal) = principal-r := by
  unfold externalLoss personalLoss
  omega

-- Identical on-chain stake and verdict exposure can be consistent
-- with different private contracts. Only these two fields are visible.
structure Seat where
  equity : Nat
  principal : Nat
  collectible : Nat
  exposure : Nat

def visible (s : Seat) := (s.equity+s.principal,s.exposure)
def atRisk (s : Seat) := personalLoss s.equity s.collectible (s.equity+s.principal)

theorem privateTerms (e p v : Nat) (borrowed : 0 < p) :
    let a : Seat := ⟨e,p,p,v⟩
    let b : Seat := ⟨e,p,0,v⟩
    visible a = visible b ∧ atRisk b < atRisk a := by
  simp [visible,atRisk,personalLoss,borrowed]

theorem unobservable :
    ¬ ∃ assess : Nat × Nat → Nat, ∀ s, assess (visible s) = atRisk s := by
  rintro ⟨f,ok⟩
  have h := privateTerms 1 19 10 (by decide)
  have a := ok ⟨1,19,19,10⟩
  have b := ok ⟨1,19,0,10⟩
  have eq := congrArg f h.1
  rw [a,b] at eq
  exact Nat.ne_of_lt h.2 eq.symm

-- Chronological events. An inflow is already spendable before the
-- corresponding payment deadline. Split a same-day event if needed.
structure Flow where
  cashIn : Nat
  due : Nat

def required : List Flow → Nat
  | [] => 0
  | x::xs => x.due + required xs - x.cashIn

def meets (cash : Nat) : List Flow → Prop
  | [] => True
  | x::xs => x.due ≤ cash+x.cashIn ∧ meets (cash+x.cashIn-x.due) xs

theorem exactReserve (xs : List Flow) (cash : Nat) :
    meets cash xs ↔ required xs ≤ cash := by
  induction xs generalizing cash with
  | nil => simp [meets,required]
  | cons x xs ih =>
    rw [meets,required,ih]
    omega

theorem minimum (xs : List Flow) :
    meets (required xs) xs ∧ ∀ cash, cash < required xs → ¬ meets cash xs := by
  constructor
  · exact (exactReserve xs _).mpr (Nat.le_refl _)
  · intro cash less ok
    exact Nat.not_le.mpr less ((exactReserve xs cash).mp ok)

theorem delayedRelease (xs : List Flow) (due amount : Nat) :
    required (⟨amount,due⟩::xs) ≤
      required (⟨0,due⟩::⟨amount,0⟩::xs) := by
  simp only [required]
  omega

theorem oneBlockLate (due amount : Nat) (enough : due ≤ amount) :
    required [⟨amount,due⟩] = 0 ∧ required [⟨0,due⟩,⟨amount,0⟩] = due := by
  simp only [required]
  omega

end Bitaid.Funding
