import Coverage

namespace Bitaid.Portfolio
open Coverage

-- §4, §11.7.1. Each row is a separate incident with one aggregate
-- responder liability plan. Intra-incident shares are already combined.
-- Rows are ordered and settled, with no top-ups or reorgs between them.
structure Incident where
  need : Nat
  layers : List Layer

def draw (v : View) (c : Incident) := plan .liability v c.need c.layers
def keys (v : View) (c : Incident) := (draw v c).map Prod.fst

def after (v : View) (c : Incident) : View :=
  fun k => if k ∈ keys v c then .spent else v k

def finish (v : View) (xs : List Incident) := xs.foldl after v

def inputs (v : View) : List Incident → List Nat
  | [] => []
  | c::cs => keys v c ++ inputs (after v c) cs

def payments (v : View) : List Incident → List Nat
  | [] => []
  | c::cs => funded (draw v c) :: payments (after v c) cs

theorem usedLive (v : View) (c : Incident) (k : Nat) (used : k ∈ keys v c) :
    v k = .live := by
  apply Classical.byContradiction
  intro no
  exact unavailable .liability v c.need k c.layers no used

theorem consumed (v : View) (xs : List Incident) (k : Nat) :
    finish v xs k = if k ∈ inputs v xs then .spent else v k := by
  induction xs generalizing v with
  | nil => simp [inputs,finish]
  | cons c cs ih =>
    change finish (after v c) cs k = _
    rw [ih,inputs]
    by_cases h : k ∈ keys v c <;> simp [h,after]

theorem excluded (v : View) (xs : List Incident) (k : Nat) (no : v k ≠ .live) :
    k ∉ inputs v xs := by
  induction xs generalizing v with
  | nil => simp [inputs]
  | cons c cs ih =>
    have h : k ∉ keys v c := fun u => no (usedLive v c k u)
    rw [inputs,List.mem_append]
    exact fun m => m.elim h (ih _ (by simpa [after,h] using no))

theorem globalUniqueness (v : View) (xs : List Incident) : (inputs v xs).Nodup := by
  induction xs generalizing v with
  | nil => simp [inputs]
  | cons c cs ih =>
    rw [inputs,List.nodup_append]
    refine ⟨uniqueInputs _ _ _ _,ih _,?_⟩
    intro k hk j hj eq
    subst j
    exact excluded (after v c) cs k (by simp [after,hk]) hj

theorem origin (v : View) (xs : List Incident) (k : Nat) (h : k ∈ inputs v xs) :
    ∃ c ∈ xs, ∃ l ∈ c.layers, l.op = k := by
  induction xs generalizing v with
  | nil => contradiction
  | cons c cs ih =>
    rw [inputs,List.mem_append] at h
    rcases h with now | later
    · obtain ⟨⟨j,x⟩,mem,eq⟩ := List.mem_map.mp now
      change j = k at eq
      subst j
      obtain ⟨_,_,l,inList,id,_⟩ := charges .liability v c.need c.layers k x mem
      exact ⟨c,by simp,l,inList,id⟩
    · obtain ⟨d,hd,hx⟩ := ih _ later
      exact ⟨d,List.mem_cons_of_mem _ hd,hx⟩

-- A prior incident cannot change a distinct dedicated source.
def separate (xs : List Incident) (k : Nat) :=
  ∀ c ∈ xs, ∀ l ∈ c.layers, l.op ≠ k

theorem isolated (v : View) (xs : List Incident) (k : Nat) (safe : separate xs k) :
    finish v xs k = v k := by
  have unused : k ∉ inputs v xs := by
    intro h
    obtain ⟨c,hc,l,hl,id⟩ := origin v xs k h
    exact safe c hc l hl id
  simp [consumed,unused]

theorem disjointPayment (v : View) (xs : List Incident) (c : Incident)
    (distinct : (c.layers.map Layer.op).Nodup)
    (safe : ∀ l ∈ c.layers, separate xs l.op) :
    funded (draw (finish v xs) c) = funded (draw v c) := by
  unfold draw
  rw [fullFunding _ _ _ _ distinct, fullFunding _ _ _ _ distinct]
  have same : c.layers.map (available (finish v xs) .liability) =
      c.layers.map (available v .liability) := by
    apply List.map_congr_left
    intro l hl
    simp [available, isolated v xs l.op (safe l hl)]
  rw [same]

end Bitaid.Portfolio
