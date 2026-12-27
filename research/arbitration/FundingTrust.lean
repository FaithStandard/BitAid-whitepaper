import Funding
import Core.Foundation.Characterization

namespace Bitaid.FundingTrust
open Factoring Funding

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

def frozen : Growth Receipt where
  grow r s := r = s
  refl _ := rfl

abbrev Claim := Receipt → Terms → Prop
def durable (p : Claim) := Verifiable oracle () id frozen.grow p

theorem factors (p : Claim) :
    durable p ↔ Determined p ∧ CertifiableGiven oracle () () p ∧
      Factoring.Monotone frozen p := by
  have hc : Cohesive frozen id := by
    intro l m h
    change l = m at h
    subst m
    exact .refl _
  exact characterization_cohesive (S := oracle) (G := frozen) (eR := ())
    (eC := ()) oracle_closed () id trivial trivial hc p

def sized (r : Receipt) : Prop :=
  Capacity.unit r.exposure r.tenths r.fee ≤ r.amount

theorem amountCheck : durable (fun r _ => sized r) := by
  apply (factors _).mpr
  refine ⟨fun _ _ _ => Iff.rfl, ?_, ?_⟩
  · exact ⟨Unit, (), fun t _ => sized t.1, trivial,
      fun _ _ => ⟨fun h => ⟨(),h⟩,fun ⟨_,h⟩ => h⟩⟩
  · intro l m _ h g
    change l = m at g
    exact g ▸ h

def personalTwice (r : Receipt) (t : Terms) :=
  sized r ∧ 2*r.exposure ≤ personalLoss (r.amount-t.borrowed) t.recourse r.amount

theorem privateRisk : ¬ durable personalTwice := by
  intro valid
  have eq := ((factors _).mp valid).1 ⟨20,10,40,1⟩ ⟨19,19⟩ ⟨19,0⟩
  have yes : personalTwice ⟨20,10,40,1⟩ ⟨19,19⟩ := by
    simp [personalTwice,sized,Capacity.unit,personalLoss]
  have no := eq.mp yes
  simp [personalTwice,personalLoss] at no

end Bitaid.FundingTrust
