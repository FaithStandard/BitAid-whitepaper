import Settlement
import Core.Foundation.Characterization

/- Direct application of Factoring Trust, Paper 1, to one local record.
   The library's "oracle" stratum permits all predicates. It is unrelated
   to the Bitaid oracle pool. The commitment is the full log (identity). -/
namespace Bitaid.Settlement
open Factoring

def history : Growth Log where
  grow l m := ∃ rs : List Request, rs.foldl step l = m
  refl _ := ⟨[], rfl⟩

abbrev ClaimHere := Log → Bool → Prop
def Durable (p : ClaimHere) := Verifiable oracle () id history.grow p

theorem factors (p : ClaimHere) :
    Durable p ↔ Determined p ∧ CertifiableGiven oracle () () p ∧ Factoring.Monotone history p := by
  have hc : Cohesive history id := by
    intro l m h
    change l = m at h
    subst m
    exact .refl _
  exact characterization_cohesive (S := oracle) (G := history) (eR := ())
    (eC := ()) oracle_closed () id trivial trivial hc p

-- The context bit represents whether another signer signed privately.
def recorded (s : Spend) : ClaimHere := fun l _ => l.spent = some s
def emptySpend : ClaimHere := fun l _ => l.spent = none
def noOtherSignature : ClaimHere := fun _ other => other = false

theorem authorizedPersists (s : Spend) : Durable (recorded s) := by
  apply (factors _).mpr
  refine ⟨fun _ _ _ => Iff.rfl, ?_, ?_⟩
  · exact ⟨Unit, (), fun t _ => t.1.spent = some s, trivial,
      fun _ _ => ⟨fun h => ⟨(), h⟩, fun ⟨_, h⟩ => h⟩⟩
  · intro l m _ h growth
    obtain ⟨rs, rfl⟩ := growth
    exact (keep l rs).1 s h

theorem emptyCanChange : ¬ Durable emptySpend := by
  intro h
  have mono := ((factors _).mp h).2.2
  have fails := mono {} {spent := some (.incident 1)} false rfl
    ⟨[.sign (.incident 1)], by decide⟩
  change some (Spend.incident 1) = none at fails
  contradiction

theorem privateActivityUndetermined : ¬ Durable noOtherSignature := by
  intro h
  have same := ((factors _).mp h).1 {} false true
  exact Bool.noConfusion (show true = false from same.mp rfl)

end Bitaid.Settlement
