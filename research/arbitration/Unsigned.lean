import Std

/- Draft #84, e92406b5, §§3.6 and 10.7. One round at a time.
   The caller supplies a consistent replay of the current roster. Heights
   are inclusive. A gap (including an unchecked posting) is not absence.
   Decisions classify the route, not permission to spend or a final award. -/
namespace Bitaid.Unsigned

def initialDeadline (h0 : Nat) := h0 + 1008

-- Only missing parts enter this test. Nonces run from the opening,
-- partial signatures from the first valid complete caller bundle.
inductive Missing where
  | nonce (opened : Nat)
  | partialSig (bundle : Nat)
  deriving Repr

def due : Missing → Nat
  | .nonce opened => opened + 144
  | .partialSig bundle => bundle + 144

def counts (d : Nat) : Missing → Bool
  | .nonce opened => decide (opened + 144 ≤ d)
  | .partialSig bundle => decide (bundle ≤ d)

def nextDeadline (d depth : Nat) (m : Missing) :=
  max d (due m + depth + 432)

theorem fullRound (d depth : Nat) (m : Missing) :
    d ≤ nextDeadline d depth m ∧
    due m + depth + 144 + 144 + 144 ≤ nextDeadline d depth m := by
  unfold nextDeadline
  omega

inductive Intake where
  | incomplete
  | empty
  | seated
  deriving Repr

inductive Route where
  | pending
  | returnAll
  | replaceRoster (deadline : Nat)
  | incidentOnly
  | unsignedOnly
  deriving DecidableEq, Repr

structure Round where
  intake : Intake := .seated
  -- Some b denotes a complete bundle for this roster. A timely
  -- complete bundle already contains every nonce.
  bundle : Option Nat := none
  -- For a bundle, all valid seat parts arrived by b + 144 and are buried.
  partsReady : Bool := false
  -- Without a timely bundle, report an opening only if nonces are missing.
  missingNoncesFrom : Option Nat := none
  deriving Repr

-- tip is the height observed, depth the fixed burial depth. The last
-- allowed block must have passed even if depth is zero.
def buried (tip depth h : Nat) : Bool := decide (h < tip ∧ h + depth ≤ tip)

def defaultRoute (tip depth d : Nat) (m : Missing) : Route :=
  if counts d m && buried tip depth (due m) then
    .replaceRoster (nextDeadline d depth m)
  else .pending

def classify (tip depth d : Nat) (replay : Option Round) : Route :=
  match replay with
  | none => .pending
  | some r =>
    match r.intake with
    | .incomplete => .pending
    | .empty => .returnAll
    | .seated =>
      if let some b := r.bundle.filter (· ≤ d) then
        if r.partsReady then .incidentOnly
        else defaultRoute tip depth d (.partialSig b)
      else if let some o := r.missingNoncesFrom.filter (· + 144 ≤ d) then
        defaultRoute tip depth d (.nonce o)
      else if buried tip depth d then .unsignedOnly
      else .pending

theorem replayGap (tip depth d : Nat) :
    classify tip depth d none = .pending := rfl

theorem timelyBundle (tip depth d b : Nat) (ready : Bool) (o : Option Nat)
    (hb : b ≤ d) :
    classify tip depth d (some {
      bundle := some b, partsReady := ready, missingNoncesFrom := o }) ≠ .unsignedOnly := by
  cases ready <;> simp [classify, Option.filter, hb, defaultRoute] <;> split <;> simp

theorem lastBlockDefault (tip depth d : Nat)
    (passed : d + 144 < tip) (deep : d + 144 + depth ≤ tip) :
    classify tip depth d (some { bundle := some d }) =
      .replaceRoster (d + 144 + depth + 432) := by
  simp [classify, Option.filter, defaultRoute, counts, buried, due, passed, deep,
    nextDeadline]
  omega

theorem unsignedRequiresBurial (tip depth d : Nat) (r : Option Round)
    (h : classify tip depth d r = .unsignedOnly) : buried tip depth d = true := by
  unfold classify at h
  split at h
  · contradiction
  split at h <;> try contradiction
  unfold defaultRoute at h
  repeat' first | contradiction | assumption | split at h

-- Evaluate only on unsignedOnly, using the final D and postings observed
-- through the inclusive replay height. Author and fee validity are inputs.
-- §10.7 certificate/queue admission is separate. Its seat-key condition
-- does not specify how to admit the caller allowed by §3.6.
inductive Author where
  | seat
  | caller
  | outsider
  deriving DecidableEq, Repr

structure Posting where
  author : Author
  height : Nat
  feeLocked : Bool
  deriving Repr

def valid (d : Nat) (p : Posting) : Bool :=
  p.author != .outsider && p.feeLocked && decide (d < p.height ∧ p.height ≤ d + 1008)

def claimed (d : Nat) (ps : List Posting) (a : Author) : Bool :=
  ps.any fun p => p.author == a && valid d p

inductive ClaimRoute where
  | pending
  | panel
  | noClaim
  deriving DecidableEq, Repr

-- panel includes waiting for a certificate, a verdict or appeals.
-- firstVerdict is the first anchored verdict, not the end of appeals.
def claims (d throughHeight : Nat) (record : Option (List Posting))
    (firstVerdict : Option Nat) : ClaimRoute :=
  match record with
  | none => .pending
  | some ps =>
    if claimed d ps .seat then .panel
    else if throughHeight < d + 1008 then .pending
    else if claimed d ps .caller then
      if firstVerdict.any (· ≤ d + 1008 + 2016) then .panel
      else if throughHeight < d + 1008 + 2016 then .pending
      else .noClaim
    else .noClaim

theorem seatPreservesClaim (d h : Nat) (ps : List Posting) (v : Option Nat)
    (p : Posting) (mem : p ∈ ps) (seat : p.author = .seat) (ok : valid d p = true) :
    claims d h (some ps) v = .panel := by
  have hit : claimed d ps .seat = true :=
    List.any_eq_true.mpr ⟨p, mem, by simp [seat, ok]⟩
  simp [claims, hit]

theorem noClaimIff (d h : Nat) (ps : List Posting) (v : Option Nat) :
    claims d h (some ps) v = .noClaim ↔
      claimed d ps .seat = false ∧ d + 1008 ≤ h ∧
      (claimed d ps .caller = false ∨
        (d + 1008 + 2016 ≤ h ∧ v.any (· ≤ d + 1008 + 2016) = false)) := by
  simp only [claims]
  repeat' split
  all_goals simp_all <;> omega

example : classify 2000 6 1008 (some { intake := .incomplete }) = .pending := by decide
example : classify 2000 6 1008 (some { intake := .empty }) = .returnAll := by decide
example : classify 1157 6 1008 (some { bundle := some 1008 }) = .pending := by decide
example : classify 1014 6 1008 (some { missingNoncesFrom := some 864 }) =
    .replaceRoster 1446 := by decide
example : classify 1014 6 1008 (some { missingNoncesFrom := some 865 }) =
    .unsignedOnly := by decide
example : claims 1008 2016 (some [⟨.seat, 1008, true⟩, ⟨.seat, 2017, true⟩,
    ⟨.outsider, 1009, true⟩, ⟨.caller, 2016, false⟩]) none = .noClaim := by decide
example : claims 1008 4031 (some [⟨.caller, 1009, true⟩]) none = .pending := by decide
example : claims 1008 4032 (some [⟨.caller, 2016, true⟩]) (some 4032) = .panel := by decide
example : claims 1008 4033 (some [⟨.caller, 2016, true⟩]) (some 4033) = .noClaim := by decide
example : claims 1008 4033 (some [⟨.caller, 1009, true⟩, ⟨.seat, 2016, true⟩])
    none = .panel := by decide

end Bitaid.Unsigned
