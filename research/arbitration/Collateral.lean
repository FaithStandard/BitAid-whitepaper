import Std

/- Standalone model of layer0.compute_source_draw and the ordered cap loop
   in stall.allocate_insurer_sources. A skipped source remains unspent.
   This mechanism is distinct from the unsigned-case deposit. -/
namespace Bitaid.Collateral

def draw (a want k : Nat) : Nat :=
  let raw := min a want
  let safe := if raw = a then a else min raw (a - 330)
  if k = 0 ∨ safe < 330 * k then 0 else safe

def Fits (a want k x : Nat) : Prop :=
  x ≤ a ∧ x ≤ want ∧ (x = 0 ∨ (0 < k ∧ 330*k ≤ x ∧ (x = a ∨ x+330 ≤ a)))

theorem bounded (a want k : Nat) : Fits a want k (draw a want k) := by
  unfold Fits draw
  dsimp only
  split <;> split <;> omega

theorem maximal (a want k x : Nat) (hx : Fits a want k x) : x ≤ draw a want k := by
  unfold Fits at hx
  unfold draw
  dsimp only
  split <;> split <;> omega

theorem remainder (a want k : Nat) (h : 0 < draw a want k) :
    let x := draw a want k
    x + (a-x) = a ∧ (a-x = 0 ∨ 330 ≤ a-x) := by
  have b := bounded a want k
  unfold Fits at b
  dsimp only
  omega

-- One position per verified source. Identity denotes a canonical outpoint.
structure Source where
  op : Nat
  amount : Nat

def plan (cap k : Nat) : List Source → List (Nat × Nat)
  | [] => []
  | s :: ss =>
    let x := draw s.amount cap k
    if x = 0 then plan cap k ss
    else (s.op,x) :: plan (cap-x) k ss

theorem totalBound (cap k : Nat) (ss : List Source) :
    ((plan cap k ss).map Prod.snd).sum ≤ cap := by
  induction ss generalizing cap with
  | nil => simp [plan]
  | cons s ss ih =>
    rw [plan]
    split
    · exact ih cap
    · simp only [List.map_cons, List.sum_cons]
      have h := (bounded s.amount cap k).2.1
      have := ih (cap - draw s.amount cap k)
      omega

theorem orderedSubset (cap k : Nat) (ss : List Source) :
    ((plan cap k ss).map Prod.fst).Sublist (ss.map Source.op) := by
  induction ss generalizing cap with
  | nil => simp [plan]
  | cons s ss ih =>
    rw [plan]
    split
    · exact List.Sublist.cons _ (ih cap)
    · exact List.Sublist.cons₂ _ (ih _)

theorem noReuse (cap k : Nat) (ss : List Source) (h : (ss.map Source.op).Nodup) :
    ((plan cap k ss).map Prod.fst).Nodup :=
  h.sublist (orderedSubset cap k ss)

-- Legacy per-case planner rejects any repeated source up front.
def checked (cap k : Nat) (ss : List Source) :=
  if (ss.map Source.op).Nodup then some (plan cap k ss) else none

theorem rejectRepeat (cap k : Nat) (ss : List Source) (h : ¬ (ss.map Source.op).Nodup) :
    checked cap k ss = none := by simp [checked, h]

-- Composition needs a common admission check for overlapping liabilities.
def a : Source := ⟨7,1000⟩
example : checked 1000 1 [a] = some [(7,1000)] := by decide
example : checked 2000 1 [a,a] = none := by decide
example : draw 100000 99800 2 = 99670 := by decide
example : draw 900 700 2 = 0 := by decide
-- Greedy priority may leave an underfunded tail even if reordering would fill it.
example : plan 1000 1 [⟨1,800⟩,⟨2,1000⟩] = [(1,800)] := by decide
example : plan 1000 1 [⟨2,1000⟩,⟨1,800⟩] = [(2,1000)] := by decide

-- One durable source map across cases. Nat abstracts the full authorization
-- identity, including case, escrow version and child. An error publishes no map.
abbrev Ledger := Nat → Option Nat
abbrev Entry := Nat × Nat

def reserve (l : Ledger) : List Entry → Option Ledger
  | [] => some l
  | (key,auth) :: tail =>
    if l key = none ∨ l key = some auth then
      reserve (fun j => if j = key then some auth else l j) tail
    else none

theorem preserves (l next : Ledger) (batch : List Entry)
    (ok : reserve l batch = some next) (key auth : Nat) (old : l key = some auth) :
    next key = some auth := by
  induction batch generalizing l with
  | nil => simp [reserve] at ok; exact ok ▸ old
  | cons e tail ih =>
    rcases e with ⟨k,a⟩
    rw [reserve] at ok
    split at ok
    · apply ih _ ok
      by_cases h : key = k
      · subst k
        simp_all
      · simp [h, old]
    · contradiction

theorem includesAll (l next : Ledger) (batch : List Entry)
    (ok : reserve l batch = some next) (key auth : Nat) (mem : (key,auth) ∈ batch) :
    next key = some auth := by
  induction batch generalizing l with
  | nil => simp at mem
  | cons e tail ih =>
    rcases e with ⟨k,a⟩
    rw [reserve] at ok
    split at ok
    · rcases List.mem_cons.mp mem with eq | rest
      · cases eq
        exact preserves _ _ tail ok _ _ (by simp)
      · exact ih _ ok rest
    · contradiction

theorem acrossCases (l m n : Ledger) (first second : List Entry)
    (s1 : reserve l first = some m) (s2 : reserve m second = some n)
    (key a b : Nat) (h1 : (key,a) ∈ first) (h2 : (key,b) ∈ second) : a = b :=
  Option.some.inj ((preserves m n second s2 key a
    (includesAll l m first s1 key a h1)).symm.trans (includesAll m n second s2 key b h2))

end Bitaid.Collateral
