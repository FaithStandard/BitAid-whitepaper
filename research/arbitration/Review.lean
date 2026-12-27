import Std

/- Bitaid §10.3 and §12. Arithmetic and implications only.
   One alternative on fault, fixed electorate, valid votes, no replacements.
   No theorem identifies people's intentions or authorizes a spend. -/
namespace Bitaid

-- An admission decision sees an observable transcript. These theorems
-- make no assumption about how likely identical observations are.
theorem sameAdmission {World Evidence : Type} (observe : World → Evidence)
    (decideAdmission : Evidence → Bool) (x y : World) (h : observe x = observe y) :
    decideAdmission (observe x) = decideAdmission (observe y) := congrArg decideAdmission h

theorem noPerfectSeparation {World Evidence : Type} (observe : World → Evidence)
    (aligned : World → Bool) (x y : World)
    (same : observe x = observe y) (different : aligned x ≠ aligned y) :
    ¬ ∃ decideAdmission : Evidence → Bool, ∀ w, decideAdmission (observe w) = aligned w := by
  intro h
  obtain ⟨decideAdmission, correct⟩ := h
  apply different
  rw [← correct x, ← correct y, same]

-- Population accounting. A slot has one vote. No independence assumption.
def feasible (e k b v : Nat) : Prop :=
  k ≤ e ∧ b ≤ e ∧ v ≤ b ∧ v ≤ k ∧ b - v ≤ e - k

theorem drawBounds (e k b v : Nat) (h : feasible e k b v) :
    b - (e - k) ≤ v ∧ v ≤ min k b := by
  unfold feasible at h
  omega

-- Every count between the bounds is possible as a subset composition.
theorem drawRange (e k b v : Nat) (hk : k ≤ e) (hb : b ≤ e) :
    feasible e k b v ↔ b - (e - k) ≤ v ∧ v ≤ min k b := by
  unfold feasible
  omega

-- For a registry of n seats including k aligned with one alternative,
-- remove y non-supporters before a draw. The eligible share
-- need not equal the original share.
theorem exclusionRaisesShare (n k y : Nat) (hk : 0 < k) (hy : 0 < y)
    (ok : k + y ≤ n) : k * (n - y) < k * n := by
  exact Nat.mul_lt_mul_of_pos_left (by omega) hk

-- Scheduled sizes for expansion only (e >= 12).
def seats (e : Nat) := min 90 (4 * e / 5)
def overturn (b v : Nat) : Prop := 2 * b ≤ 3 * v
def expelBar (b v : Nat) : Prop := 24 ≤ v ∧ 4 * b ≤ 5 * v

theorem minorityVeto (b against : Nat) (h : b < 3 * against)
    (ok : against ≤ b) : ¬ overturn b (b - against) := by
  unfold overturn
  omega

theorem bareMajorityInsufficient (b v : Nat) (hb : 4 ≤ b)
    (h : 2 * v ≤ b + 1) : ¬ overturn b v := by
  unfold overturn
  omega

theorem expelRequiresOverturn (b v : Nat) (h : expelBar b v) : overturn b v := by
  unfold expelBar at h
  unfold overturn
  omega

theorem expelPossibleWithUnanimity (e : Nat) :
    expelBar (seats e) (seats e) ↔ 30 ≤ e := by
  unfold expelBar seats
  omega

-- Exact existence test for the final fault threshold, ignoring early closure.
theorem expelTallyPossible (e k : Nat) (hk : k ≤ e) :
    (∃ v, feasible e k (seats e) v ∧ expelBar (seats e) v) ↔
      30 ≤ e ∧ 24 ≤ k ∧ 4 * seats e ≤ 5 * k := by
  constructor
  · intro h
    obtain ⟨v, hv, ht⟩ := h
    unfold feasible at hv
    unfold expelBar at ht
    unfold seats at *
    omega
  · intro h
    refine ⟨min k (seats e), ?_⟩
    unfold feasible expelBar
    unfold seats at *
    omega

-- Exactly 31 launch members, three original judges excluded. Same fault votes
-- under two readings of the launch provision, assuming unanimity.
example : seats 28 = 22 ∧ ¬ expelBar (seats 28) (seats 28) ∧ expelBar 28 28 := by
  unfold expelBar seats
  omega

-- Full review, identical fault/pay support assumed. p is contained in r1.
def reachesEnd90 (p r1 r2 : Nat) : Prop :=
  0 < p ∧ 15 ≤ r1 ∧ 30 ≤ r1 + r2

-- Early stopping matters even if every later seat would dissent.
example : ¬ reachesEnd90 0 27 30 ∧ expelBar 90 (27+30+30) := by
  unfold reachesEnd90 expelBar
  omega

-- 102 of 200 members, three non-supporters excluded. Distinct possible draws.
example : feasible 197 102 90 46 ∧ ¬ overturn 90 46 ∧
    feasible 197 102 90 72 ∧ reachesEnd90 2 24 24 ∧ expelBar 90 (24+24+24) := by
  unfold feasible overturn reachesEnd90 expelBar
  omega

-- Necessary case-local conditions, not sufficient to authorize a transaction.
structure Exposure (Seat : Type) where
  votedForFinding : Seat → Prop
  priorStrike : Seat → Prop
  scheduled : Nat
  matchingFault : Nat

def eligibleForExpulsion {Seat : Type} (c : Exposure Seat) (s : Seat) : Prop :=
  c.votedForFinding s ∧ c.priorStrike s ∧ expelBar c.scheduled c.matchingFault

theorem bystanderExcluded {Seat : Type} (c : Exposure Seat) (s : Seat)
    (h : ¬ c.votedForFinding s) : ¬ eligibleForExpulsion c s :=
  fun eligible => h eligible.1

-- Growth and turnover accounting. g additions, t replacements, fixed labels.
-- A full year with 52 backlog windows + 1 annual opening, 50 to 103 seats.
theorem growthMajority (wins : Nat) : 103 < 2 * wins ↔ 52 ≤ wins := by omega

theorem slowEntryBound (n k g t finalSupport : Nat)
    (bound : finalSupport ≤ k + g + t) (safe : 2 * (k + t) + g ≤ n) :
    2 * finalSupport ≤ n + g := by omega

-- A complete annual cohort is counted by admitted seats, before seasoning.
-- g = net new seats, t = turnover, w = successful new admissions for this
-- bloc, d = departed supporters. No assumption of loyal incumbents switching.
theorem majorityAccounting (n k g t w d finalSupport : Nat)
    (balance : finalSupport + d = k + w) (openings : w ≤ g + t) :
    (n + g < 2 * finalSupport ↔ n + g + 2*d < 2*k + 2*w) ∧
    (n + g < 2 * finalSupport → n + 2*d < 2*k + g + 2*t) := by
  omega

-- A bloc winning at most half the new seats cannot acquire a strict
-- majority by net growth alone, even over multiple years aggregated.
theorem growthOnly (n k g w : Nat) (initial : 2*k ≤ n) (admissions : 2*w ≤ g) :
    2*(k+w) ≤ n+g := by omega

end Bitaid
