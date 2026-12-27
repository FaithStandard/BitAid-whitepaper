import Std

/- BitAid v6 §§4, 11.7.1, 11.8 and 12. Responder-side assessment in sats.
   Inputs are authenticated acceptance records in committed order, personal
   bond last. Each record aggregates this incident's eligible share for one
   canonical outpoint. Plan liability and discipline on the SAME snapshot,
   then combine by key before reserving any spend. A plan describes funding,
   not payment. Signature delays leave funded amounts pending. -/
namespace Bitaid.Coverage

inductive Role where
  | originalZero (escrowsAtAcceptance : Nat)
  | deeper
  | personal

structure Layer where
  op : Nat
  role : Role
  face : Nat
  share : Nat
  liabilityAuth : Nat
  disciplineAuth : Nat

inductive Risk where
  | liability
  | discipline

-- Zero authorization represents missing scope. Never renumber a successor.
def limit (r : Risk) (l : Layer) : Nat :=
  min (min l.face l.share) (match r with
    | .liability => l.liabilityAuth
    | .discipline => match l.role with
      | .originalZero n => min l.disciplineAuth (l.face / n)
      | .deeper => 0
      | .personal => l.disciplineAuth)

theorem sharedCeiling (l : Layer) (n : Nat) (h : l.role = .originalZero n) :
    limit .discipline l ≤ l.face / n := by
  simp only [limit, h]
  omega

-- One canonical view shared by all clients. Entries are unavailable for new
-- reliance while pending or spent. Reorgs require a new canonical snapshot.
inductive Status where
  | live | pending | spent
  deriving DecidableEq

abbrev View := Nat → Status

def mark (v : View) (key : Nat) (s : Status) : View :=
  fun i => if i = key then s else v i

def available (v : View) (r : Risk) (l : Layer) :=
  if v l.op = .live then limit r l else 0

def plan (r : Risk) (v : View) (need : Nat) : List Layer → List (Nat × Nat)
  | [] => []
  | l :: ls =>
    let x := min need (available v r l)
    if x = 0 then plan r v need ls
    else (l.op,x) :: plan r (mark v l.op .pending) (need-x) ls

theorem charges (r : Risk) (v : View) (need : Nat) (ls : List Layer)
    (key x : Nat) (h : (key,x) ∈ plan r v need ls) :
    v key = .live ∧ 0 < x ∧ ∃ l ∈ ls, l.op = key ∧ x ≤ limit r l := by
  induction ls generalizing v need with
  | nil => simp [plan] at h
  | cons l ls ih =>
    rw [plan] at h
    split at h
    · obtain ⟨a,b,t,c,d,e⟩ := ih _ _ h
      exact ⟨a,b,t,List.mem_cons_of_mem _ c,d,e⟩
    · rcases List.mem_cons.mp h with eq | tail
      · cases eq
        refine ⟨?_, ?_, l, by simp, rfl, ?_⟩ <;>
          unfold available at * <;> split at * <;> simp_all <;> omega
      · obtain ⟨a,b,t,c,d,e⟩ := ih _ _ tail
        unfold mark at a
        split at a
        · contradiction
        · exact ⟨a,b,t,List.mem_cons_of_mem _ c,d,e⟩

-- If the original shared layer is charged, even n equal-sized charges
-- at this rate would fit its face value. This does not promise n spends.
theorem disciplineExposure (v : View) (need : Nat) (ls : List Layer) (key x : Nat)
    (h : (key,x) ∈ plan .discipline v need ls) :
    ∃ l ∈ ls, l.op = key ∧ x ≤ l.disciplineAuth ∧
      (l.role = .personal ∨ ∃ n, l.role = .originalZero n ∧ 0 < n ∧ x*n ≤ l.face) := by
  obtain ⟨_,pos,l,mem,eq,bound⟩ := charges _ _ _ _ _ _ h
  refine ⟨l,mem,eq,?_⟩
  cases role : l.role with
  | deeper => simp [limit, role] at bound; omega
  | personal =>
    simp only [limit, role] at bound
    exact ⟨by omega, Or.inl rfl⟩
  | originalZero n =>
    simp only [limit, role] at bound
    have hn : 0 < n := by
      cases n with
      | zero => simp at bound; omega
      | succ => omega
    exact ⟨by omega, Or.inr ⟨n,rfl,hn,(Nat.le_div_iff_mul_le hn).mp (by omega)⟩⟩

theorem unavailable (r : Risk) (v : View) (need key : Nat) (ls : List Layer)
    (h : v key ≠ .live) : key ∉ (plan r v need ls).map Prod.fst := by
  intro mem
  obtain ⟨⟨k,x⟩,hp,eq⟩ := List.mem_map.mp mem
  change k = key at eq
  subst k
  exact h (charges _ _ _ _ _ _ hp).1

-- The amount drawn does not affect retirement. Even one sat removes the
-- entire input from every other stack. Change needs a new authorized record.
theorem retired (r : Risk) (v : View) (need key : Nat) (ls : List Layer) :
    key ∉ (plan r (mark v key .spent) need ls).map Prod.fst :=
  unavailable _ _ _ _ _ (by simp [mark])

theorem uniqueInputs (r : Risk) (v : View) (need : Nat) (ls : List Layer) :
    ((plan r v need ls).map Prod.fst).Nodup := by
  induction ls generalizing v need with
  | nil => simp [plan]
  | cons l ls ih =>
    rw [plan]
    split
    · exact ih _ _
    · exact List.nodup_cons.mpr ⟨unavailable _ _ _ _ _ (by simp [mark]), ih _ _⟩

theorem noSuccessorPenalty (v : View) (need : Nat) (ls : List Layer) (key x : Nat)
    (h : (key,x) ∈ plan .discipline v need ls) :
    ∃ l ∈ ls, l.op = key ∧ l.role ≠ .deeper := by
  obtain ⟨_,pos,l,mem,eq,bound⟩ := charges _ _ _ _ _ _ h
  refine ⟨l,mem,eq,fun deeper => ?_⟩
  simp [limit, deeper] at bound
  omega

def funded (xs : List (Nat × Nat)) := (xs.map Prod.snd).sum

-- With one record per source, the ordered loop attains the full aggregate
-- eligible amount up to the award. No dust or transaction fees in this model.
theorem fullFunding (r : Risk) (v : View) (need : Nat) (ls : List Layer)
    (distinct : (ls.map Layer.op).Nodup) :
    funded (plan r v need ls) = min need (ls.map (available v r)).sum := by
  induction ls generalizing v need with
  | nil => simp [funded, plan]
  | cons l ls ih =>
    obtain ⟨fresh,rest⟩ := List.nodup_cons.mp distinct
    have same : ls.map (available (mark v l.op .pending) r) = ls.map (available v r) := by
      apply List.map_congr_left
      intro t ht
      have ne : t.op ≠ l.op := fun eq => fresh (List.mem_map.mpr ⟨t,ht,eq⟩)
      simp [available, mark, ne]
    rw [plan, List.map_cons, List.sum_cons]
    split
    · rw [ih _ _ rest]
      omega
    · have step (p : Nat × Nat) (xs : List (Nat × Nat)) :
          funded (p :: xs) = p.2 + funded xs := by simp [funded]
      rw [step, ih _ _ rest, same]
      dsimp only
      omega

-- §11.7.1. Arguments are already capped assessments for ONE outpoint.
-- Independent fines and fees must first be assigned to eligible sources.
def seizure (balance award penalty separate : Nat) :=
  min balance (max award penalty + separate)

-- If both routes used this key, there is enough backing for their union.
-- The same key has a single authenticated balance and acceptance share.
theorem jointFunding (v : View) (ls : List Layer) (key a p award penalty : Nat)
    (canonical : ∀ l ∈ ls, ∀ t ∈ ls, l.op = t.op → l = t)
    (ha : (key,a) ∈ plan .liability v award ls)
    (hp : (key,p) ∈ plan .discipline v penalty ls) :
    ∃ l ∈ ls, l.op = key ∧ seizure (min l.face l.share) a p 0 = max a p := by
  obtain ⟨_,_,l,ml,el,al⟩ := charges _ _ _ _ _ _ ha
  obtain ⟨_,_,t,mt,et,pt⟩ := charges _ _ _ _ _ _ hp
  have eq := canonical l ml t mt (el.trans et.symm)
  subst t
  refine ⟨l,ml,el,?_⟩
  unfold limit at al pt
  unfold seizure
  omega

theorem overlapCredit (balance award penalty separate : Nat)
    (fits : max award penalty + separate ≤ balance) :
    seizure balance award penalty separate + min award penalty =
      award + penalty + separate := by
  unfold seizure
  omega

theorem disjointSources (a b award penalty : Nat) (ha : award ≤ a) (hb : penalty ≤ b) :
    seizure a award 0 0 + seizure b 0 penalty 0 = award + penalty := by
  unfold seizure
  omega

-- §12. Net lost pay precedes net indemnity. Junior classes receive only
-- the remainder. Recipient apportionment within a class is external.
def distribute (taken lost award : Nat) : Nat × Nat × Nat :=
  (min taken lost, min (taken-lost) award, taken-lost-award)

theorem restitution (taken lost award : Nat) :
    let (p,a,j) := distribute taken lost award
    p + a + j = taken ∧ p ≤ lost ∧ a ≤ award ∧
      (0 < a → p = lost) ∧ (0 < j → p = lost ∧ a = award) := by
  simp only [distribute]
  omega

example : distribute (seizure 100 20 50 0) 0 20 = (0,20,30) := by decide

private def stack : List Layer :=
  [⟨7,.originalZero 4,1000,400,300,400⟩,
   ⟨8,.deeper,500,500,200,500⟩, ⟨9,.personal,100,100,100,100⟩]

example : plan .liability (fun _ => .live) 550 stack = [(7,300),(8,200),(9,50)] := by decide
example : plan .discipline (fun _ => .live) 550 stack = [(7,250),(9,100)] := by decide
example : plan .liability (mark (fun _ => .live) 7 .spent) 550 stack =
    [(8,200),(9,100)] := by decide
example : plan .discipline (mark (fun _ => .live) 7 .pending) 550 stack =
    [(9,100)] := by decide

end Bitaid.Coverage
