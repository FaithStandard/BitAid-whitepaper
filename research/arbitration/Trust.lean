import Settlement

namespace Bitaid.Settlement

-- The second argument is private activity outside this signer's log.
def Durable (p : Log → Bool → Prop) : Prop :=
  (∀ l x y, p l x ↔ p l y) ∧
  (∀ l m x, p l x → (∃ rs : List Request, rs.foldl step l = m) → p m x)

def recorded (s : Spend) (l : Log) (_ : Bool) := l.spent = some s
def emptySpend (l : Log) (_ : Bool) := l.spent = none
def noOtherSignature (_ : Log) (other : Bool) := other = false

theorem authorizedPersists (s : Spend) : Durable (recorded s) := by
  refine ⟨fun _ _ _ => Iff.rfl, ?_⟩
  intro l m _ h growth
  obtain ⟨rs, rfl⟩ := growth
  exact (keep l rs).1 s h

theorem emptyCanChange : ¬ Durable emptySpend := by
  intro h
  have mono := h.2
  have fails := mono {} {spent := some (.incident 1)} false rfl
    ⟨[.sign (.incident 1)], by decide⟩
  change some (Spend.incident 1) = none at fails
  contradiction

theorem privateActivityUndetermined : ¬ Durable noOtherSignature := by
  intro h
  have same := h.1 {} false true
  exact Bool.noConfusion (show true = false from same.mp rfl)

end Bitaid.Settlement
