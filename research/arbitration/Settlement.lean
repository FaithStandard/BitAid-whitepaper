import Std

/- One funding outpoint, one honest signer, serialized durable operations.
   Natural numbers stand for exact identities, including the payout plan.
   Signing, persistence and reconstruction of the history are external. -/
namespace Bitaid.Settlement

inductive Spend where
  | incident (tx : Nat)
  | stall (plan tx : Nat)
  deriving DecidableEq, Repr

structure Log where
  spent : Option Spend := none
  cert : Option Nat := none
  deriving DecidableEq, Repr

inductive Request where
  | sign (s : Spend)
  | certify (finding : Nat)
  deriving Repr

-- A rejected request leaves the state unchanged. A retry of the same
-- decision is allowed, as in TerminalLog.authorize.
def accept (l : Log) : Request → Option Log
  | .sign s =>
    if l.spent.isSome && l.spent != some s then none
    else match s with
    | .incident _ => if l.cert.isSome then none else some {l with spent := some s}
    | .stall _ _ => some {l with spent := some s}
  | .certify d =>
    match l.spent with
    | some (.incident _) => none
    | _ => if l.cert.isSome && l.cert != some d then none else some {l with cert := some d}

def step (l : Log) (r : Request) : Log := (accept l r).getD l

def Extends (l m : Log) : Prop :=
  (∀ s, l.spent = some s → m.spent = some s) ∧
  (∀ d, l.cert = some d → m.cert = some d)

def Consistent (l : Log) : Prop :=
  ∀ tx, l.spent = some (.incident tx) → l.cert = none

theorem singleStep (l : Log) (r : Request) :
    Extends l (step l r) ∧ (Consistent l → Consistent (step l r)) := by
  rcases l with ⟨_ | (_ | _), _ | _⟩ <;> rcases r with ((_ | _) | _) <;>
    simp [step, accept, Extends, Consistent] <;> split <;> simp_all

theorem keep (l : Log) (rs : List Request) : Extends l (rs.foldl step l) := by
  induction rs generalizing l with
  | nil => exact ⟨fun _ h => h, fun _ h => h⟩
  | cons r rs ih =>
    have a := (singleStep l r).1
    have b := ih (step l r)
    exact ⟨fun s h => b.1 s (a.1 s h), fun d h => b.2 d (a.2 d h)⟩

theorem consistentAfter (l : Log) (rs : List Request) (ok : Consistent l) :
    Consistent (rs.foldl step l) := by
  induction rs generalizing l with
  | nil => exact ok
  | cons r rs ih => exact ih _ ((singleStep l r).2 ok)

theorem oneSpend (l : Log) (rs : List Request) (s t : Spend)
    (first : l.spent = some s) (later : (rs.foldl step l).spent = some t) : s = t :=
  Option.some.inj (((keep l rs).1 s first).symm.trans later)

theorem noIncidentAfterCertificate (l : Log) (rs : List Request) (d tx : Nat)
    (ok : Consistent l) (issued : l.cert = some d) :
    (rs.foldl step l).spent ≠ some (.incident tx) := by
  intro h
  have he := consistentAfter l rs ok tx h
  rw [(keep l rs).2 d issued] at he
  contradiction

-- Regression scenarios corresponding to stall_live.rs. These evaluate
-- this model only. No Rust execution or equivalence is assumed.
example : accept {} (.sign (.incident 1)) = some {spent := some (.incident 1)} := by decide
example : accept {spent := some (.incident 1)} (.sign (.incident 1)) =
    some {spent := some (.incident 1)} := by decide
example : accept {spent := some (.incident 1)} (.sign (.incident 2)) = none := by decide
example : accept {spent := some (.incident 1)} (.sign (.stall 1 2)) = none := by decide
example : accept {spent := some (.stall 1 2)} (.sign (.stall 2 2)) = none := by decide
example : accept {spent := some (.incident 1)} (.certify 1) = none := by decide
example : accept {cert := some 1} (.sign (.incident 1)) = none := by decide
example : accept {cert := some 1} (.certify 2) = none := by decide
example : accept {cert := some 1} (.sign (.stall 2 3)) =
    some {spent := some (.stall 2 3), cert := some 1} := by decide

end Bitaid.Settlement
