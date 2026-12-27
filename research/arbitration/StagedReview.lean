import Std

/- bitaid_v6_specification.html §§10.3, 12 (lines 662–666, 1401).
   One settled case. Draws, schedule, voter identity and history are external.
   At each checkpoint the binding result must include all advancing answers.
   No assumption about how ties between alternatives are broken. -/
namespace Bitaid.StagedReview

-- Each coordinate uses 0 for the case's answer and positive IDs for alternatives.
structure Vote where
  fault : Nat
  pay : Nat
  deriving DecidableEq

def uphold : Vote := ⟨0, 0⟩

-- A fixed index denotes one scheduled seat, even after a replacement.
abbrev PartialPanel (n : Nat) := Fin n → Option Vote
abbrev Panel (n : Nat) := Fin n → Vote

variable {n : Nat} {Result : Type}

def Completes (p : PartialPanel n) (v : Panel n) : Prop :=
  ∀ i a, p i = some a → v i = a

def fill (p : PartialPanel n) (fallback : Vote) : Panel n :=
  fun i => (p i).getD fallback

theorem fillCompletes (p : PartialPanel n) (a : Vote) : Completes p (fill p a) := by
  intro i b h
  simp [fill, h]

def Binds (p : PartialPanel n) (judge : Panel n → Result) (r : Result) : Prop :=
  ∀ v, Completes p v → judge v = r

theorem uniqueBinding {p : PartialPanel n} {judge : Panel n → Result} {r s : Result}
    (h : Binds p judge r) (k : Binds p judge s) : r = s :=
  (h _ (fillCompletes p uphold)).symm.trans (k _ (fillCompletes p uphold))

-- Supplementary votes can fill only missing seats. This holds for each retry.
theorem bindingPersists {p q : PartialPanel n} {judge : Panel n → Result} {r : Result}
    (h : Binds p judge r) (keep : ∀ i a, p i = some a → q i = some a) :
    Binds q judge r :=
  fun v hv => h v (fun i a ha => hv i a (keep i a ha))

theorem supplementIff (p : PartialPanel n) (judge : Panel n → Result) :
    (¬ ∃ r, Binds p judge r) ↔
      ∃ v w, Completes p v ∧ Completes p w ∧ judge v ≠ judge w := by
  constructor
  · intro h
    apply Classical.byContradiction
    intro same
    apply h
    refine ⟨judge (fill p uphold), ?_⟩
    intro v hv
    exact Classical.byContradiction fun diff =>
      same ⟨v, _, hv, fillCompletes p uphold, diff⟩
  · rintro ⟨v, w, hv, hw, diff⟩ ⟨r, h⟩
    exact diff ((h v hv).trans (h w hw).symm)

-- True requests expansion (which can wait for E ≥ 12). No remedy at this stage.
def expand (v : Panel 3) : Bool := decide (¬ ∀ i, v i = uphold)

theorem preliminaryClearance (p : PartialPanel 3) :
    Binds p expand false ↔ ∀ i, p i = some uphold := by
  constructor
  · intro h i
    have all := h _ (fillCompletes p ⟨1, 0⟩)
    simp [expand] at all
    have hi := all i
    cases e : p i with
    | none => simp [fill, e, uphold] at hi
    | some a => simpa [fill, e] using hi
  · intro h v hv
    simp [expand, show ∀ i, v i = uphold from fun i => hv i _ (h i)]

theorem preliminaryExpansion (p : PartialPanel 3) :
    Binds p expand true ↔ ∃ i a, p i = some a ∧ a ≠ uphold := by
  constructor
  · intro h
    have diff := h _ (fillCompletes p uphold)
    simp [expand] at diff
    obtain ⟨i, hi⟩ := diff
    cases e : p i with
    | none => simp [fill, e] at hi
    | some a => exact ⟨i, a, e, by simpa [fill, e] using hi⟩
  · rintro ⟨i, a, h, ha⟩ v hv
    have diff : v i ≠ uphold := (hv i a h).symm ▸ ha
    simp only [expand, decide_eq_true_eq]
    exact fun all => diff (all i)

-- Complete rounds. The three preliminary seats are prepended exactly once.
structure Review where
  prelim : Panel 3
  restFirst : List Vote
  second : List Vote
  third : List Vote

def firstPanel (r : Review) := List.ofFn r.prelim ++ r.restFirst
def throughSecond (r : Review) := firstPanel r ++ r.second
def fullPanel (r : Review) := throughSecond r ++ r.third

def support (q : Vote → Nat) (xs : List Vote) (a : Nat) : Nat :=
  if a = 0 then 0 else (xs.map q).count a

-- External selector must satisfy this contract separately for fault and pay.
-- Use 0 when there was no alternative. A tied maximum is left unspecified.
def Leading (q : Vote → Nat) (xs : List Vote) (a : Nat) : Prop :=
  (a = 0 ↔ ∀ b, support q xs b = 0) ∧ ∀ b, support q xs b ≤ support q xs a

def Selected (r : Review) (a : Vote) : Prop :=
  Leading Vote.fault (firstPanel r) a.fault ∧ Leading Vote.pay (firstPanel r) a.pay

def gate (xs : List Vote) (a : Vote) : Bool :=
  decide (xs.length ≤ 2 * support Vote.fault xs a.fault ∨
          xs.length ≤ 2 * support Vote.pay xs a.pay)

inductive Stage where
  | preliminary | first | second | final
  deriving DecidableEq

def stop (r : Review) (a : Vote) : Stage :=
  if !expand r.prelim then .preliminary
  else if !gate (firstPanel r) a then .first
  else if !gate (throughSecond r) a then .second
  else .final

theorem reachesFinal (r : Review) (a : Vote) :
    stop r a = .final ↔ expand r.prelim = true ∧
      gate (firstPanel r) a = true ∧ gate (throughSecond r) a = true := by
  unfold stop
  cases expand r.prelim <;> cases gate (firstPanel r) a <;>
    cases gate (throughSecond r) a <;> decide

theorem gateClosed (xs : List Vote) (a : Vote) :
    gate xs a = false ↔ 2 * support Vote.fault xs a.fault < xs.length ∧
      2 * support Vote.pay xs a.pay < xs.length := by
  simp [gate]

def reversed (r : Review) (a : Vote) (q : Vote → Nat) : Prop :=
  Selected r a ∧ stop r a = .final ∧
    2 * (fullPanel r).length ≤ 3 * support q (fullPanel r) (q a)

-- Necessary case-local conditions only. History and own vote come from §12.
def expulsionEligible (r : Review) (a : Vote) (priorStrike votedForWrongFault : Bool) : Prop :=
  Selected r a ∧ stop r a = .final ∧ priorStrike = true ∧ votedForWrongFault = true ∧
    24 ≤ support Vote.fault (fullPanel r) a.fault ∧
    4 * (fullPanel r).length ≤ 5 * support Vote.fault (fullPanel r) a.fault

theorem expulsionRequiresFault (r : Review) (a : Vote) (prior own : Bool)
    (h : expulsionEligible r a prior own) :
    reversed r a Vote.fault ∧ prior = true ∧ own = true := by
  obtain ⟨sel, reached, hp, ho, _, bar⟩ := h
  exact ⟨⟨sel, reached, by omega⟩, hp, ho⟩

theorem payOnlyCannotExpel (r : Review) (a : Vote)
    (_pay : reversed r a Vote.pay) (fault : ¬ reversed r a Vote.fault) :
    ∀ prior own, ¬ expulsionEligible r a prior own :=
  fun prior own h => fault (expulsionRequiresFault r a prior own h).1

-- E = 40. Pay alone reaches 6/12, then fault alone reaches 11/22.
-- Third-round ballots are immaterial to reaching that round.
private def alternating : Review :=
  ⟨fun _ => ⟨0, 1⟩, List.replicate 3 ⟨0, 1⟩ ++ List.replicate 5 ⟨1, 0⟩ ++ [uphold],
   List.replicate 6 ⟨1, 0⟩ ++ List.replicate 4 uphold, List.replicate 10 uphold⟩

example : stop alternating ⟨1, 1⟩ = .final ∧
    gate (firstPanel alternating) ⟨1, 0⟩ = false ∧
    gate (throughSecond alternating) ⟨0, 1⟩ = false := by decide

-- A counterfactual 29 of 32 fault votes cannot bypass preliminary clearance.
private def lateDissent : Review :=
  ⟨fun _ => uphold, List.replicate 9 ⟨1, 0⟩,
   List.replicate 10 ⟨1, 0⟩, List.replicate 10 ⟨1, 0⟩⟩

example : stop lateDissent ⟨1, 0⟩ = .preliminary ∧
    support Vote.fault (fullPanel lateDissent) 1 = 29 := by decide

-- A single absent vote can change the expulsion bar but not the reversal.
example : (∀ v : Nat, 25 ≤ v → v ≤ 26 → 2 * 32 ≤ 3 * v) ∧
    5 * 25 < 4 * 32 ∧ 4 * 32 ≤ 5 * 26 := by
  constructor
  · intro v lo hi
    omega
  · decide

end Bitaid.StagedReview
