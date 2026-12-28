import Funding

namespace Bitaid.FundingTrust
open Funding

-- A fixed, verified seating snapshot, not a claim that the output
-- will still be unspent in a future ledger.
structure Receipt where
  amount : Nat
  exposure : Nat
  tenths : Nat
  fee : Nat

structure Terms where
  borrowed : Nat
  recourse : Nat

def determined (p : Receipt → Terms → Prop) : Prop :=
  ∀ r x y, p r x ↔ p r y

def sized (r : Receipt) : Prop :=
  Capacity.unit r.exposure r.tenths r.fee ≤ r.amount

theorem amountCheck : determined (fun r _ => sized r) := fun _ _ _ => Iff.rfl

def personalTwice (r : Receipt) (t : Terms) :=
  sized r ∧ 2*r.exposure ≤ personalLoss (r.amount-t.borrowed) t.recourse r.amount

theorem privateRisk : ¬ determined personalTwice := by
  intro valid
  have eq := valid ⟨20,10,40,1⟩ ⟨19,19⟩ ⟨19,0⟩
  have yes : personalTwice ⟨20,10,40,1⟩ ⟨19,19⟩ := by
    simp [personalTwice,sized,Capacity.unit,personalLoss]
  have no := eq.mp yes
  simp [personalTwice,personalLoss] at no

end Bitaid.FundingTrust
