import Portfolio

namespace Bitaid.Resilience
open Coverage Portfolio

-- All amounts below are net eligible capacity before transaction fees.
-- A prior incident's spending of a shared outpoint removes this client's
-- entire authorized amount on that outpoint, regardless of the draw.
def capacity (v : View) (ls : List Layer) :=
  (ls.map (available v .liability)).sum

def removed (v : View) (xs : List Incident) (ls : List Layer) :=
  (ls.map (fun l => if l.op ∈ inputs v xs then available v .liability l else 0)).sum

theorem partition (v : View) (xs : List Incident) (ls : List Layer) :
    capacity (finish v xs) ls + removed v xs ls = capacity v ls := by
  induction ls with
  | nil => simp [capacity,removed]
  | cons l ls ih =>
    simp only [capacity,removed,List.map_cons,List.sum_cons] at ih ⊢
    by_cases h : l.op ∈ inputs v xs
    · simp [available,consumed,h] at ih ⊢
      omega
    · simp [available,consumed,h] at ih ⊢
      omega

theorem remaining (v : View) (xs : List Incident) (c : Incident)
    (distinct : (c.layers.map Layer.op).Nodup) :
    funded (draw (finish v xs) c) =
      min c.need (capacity v c.layers - removed v xs c.layers) := by
  have h := partition v xs c.layers
  rw [show capacity v c.layers - removed v xs c.layers =
        capacity (finish v xs) c.layers by omega]
  exact fullFunding _ _ _ _ distinct

theorem paymentLoss (v : View) (xs : List Incident) (c : Incident)
    (distinct : (c.layers.map Layer.op).Nodup) :
    funded (draw v c) - funded (draw (finish v xs) c) =
      removed v xs c.layers - (capacity v c.layers - c.need) := by
  have init : funded (draw v c) = min c.need (capacity v c.layers) :=
    fullFunding _ _ _ _ distinct
  rw [init,remaining v xs c distinct]
  have := partition v xs c.layers
  omega

theorem resilientIff (v : View) (xs : List Incident) (c : Incident)
    (distinct : (c.layers.map Layer.op).Nodup) :
    funded (draw (finish v xs) c) = c.need ↔
      c.need + removed v xs c.layers ≤ capacity v c.layers := by
  rw [remaining v xs c distinct]
  have := partition v xs c.layers
  omega

-- Robustness to every ordering of a given set. No assumption that
-- all shared links are simultaneously reachable by rival claimants.
theorem everyOrder (v : View) (xs : List Incident) (c : Incident)
    (distinct : (c.layers.map Layer.op).Nodup) :
    (∀ ys, xs.Perm ys → funded (draw (finish v ys) c) = c.need) ↔
    (∀ ys, xs.Perm ys → c.need + removed v ys c.layers ≤ capacity v c.layers) := by
  simp only [resilientIff v _ c distinct]

theorem noRefill (v : View) (xs ys : List Incident) (c : Incident)
    (distinct : (c.layers.map Layer.op).Nodup) :
    funded (draw (finish v (xs ++ ys)) c) ≤ funded (draw (finish v xs) c) := by
  have eq : finish v (xs ++ ys) = finish (finish v xs) ys := by
    simp [finish]
  rw [eq,remaining (finish v xs) ys c distinct]
  have init : funded (draw (finish v xs) c) =
      min c.need (capacity (finish v xs) c.layers) := fullFunding _ _ _ _ distinct
  rw [init]
  omega

-- For a fixed snapshot, an insurer can expose a floor by deleting
-- every non-dedicated layer. This need not be an attainable worst case.
def independent (v : View) (own : Nat → Bool) (ls : List Layer) :=
  (ls.map (fun l => if own l.op then available v .liability l else 0)).sum

theorem floor (v : View) (xs : List Incident) (c : Incident) (own : Nat → Bool)
    (distinct : (c.layers.map Layer.op).Nodup)
    (exclusive : ∀ k, own k = true → separate xs k) :
    min c.need (independent v own c.layers) ≤ funded (draw (finish v xs) c) := by
  have bound (ls : List Layer) :
      independent v own ls ≤ capacity (finish v xs) ls := by
    induction ls with
    | nil => simp [independent,capacity]
    | cons l ls ih =>
      simp only [independent,capacity,List.map_cons,List.sum_cons] at ih ⊢
      apply Nat.add_le_add _ ih
      cases h : own l.op with
      | false => simp
      | true => simp [available,isolated v xs l.op (exclusive l.op h)]
  have init : funded (draw (finish v xs) c) =
      min c.need (capacity (finish v xs) c.layers) := fullFunding _ _ _ _ distinct
  rw [init]
  have := bound c.layers
  omega

def live : View := fun _ => .live
def shared (share : Nat) : Layer := ⟨7,.originalZero 2,10,share,share,0⟩
def backup : Layer := ⟨8,.deeper,2,2,2,0⟩
def small : Incident := ⟨2,[shared 2,backup]⟩
def large : Incident := ⟨8,[shared 8]⟩

-- Insurance portion only. The personal bond is intentionally excluded.
theorem orderEffect :
    payments live [small,large] = [2,0] ∧ payments live [large,small] = [8,2] ∧
    removed live [small] large.layers = 8 ∧ removed live [large] small.layers = 2 := by
  decide

-- Counterfactual reshaping before acceptance, keeping 12 units of face
-- value, the original client authorization limits and both backup units.
def dedicatedSmall : Incident := ⟨2,[⟨1,.originalZero 1,2,2,2,0⟩,backup]⟩
def dedicatedLarge : Incident := ⟨8,[⟨2,.originalZero 1,8,8,8,0⟩]⟩

theorem separateOutputs :
    payments live [dedicatedSmall,dedicatedLarge] = [2,8] ∧
    payments live [dedicatedLarge,dedicatedSmall] = [8,2] := by decide

-- Three clients. Each has a dedicated primary of two, followed by
-- one common backup of six with four authorized to each client.
def pooled (id amount : Nat) : Incident :=
  ⟨amount,[⟨id,.originalZero 1,2,2,2,0⟩,⟨9,.deeper,6,4,4,0⟩]⟩

def individual (id amount : Nat) : Incident :=
  ⟨amount,[⟨id,.originalZero 1,4,4,4,0⟩]⟩

theorem equalCapital :
    payments live [pooled 1 6] = [6] ∧ payments live [individual 1 6] = [4] ∧
    payments live [pooled 1 6,pooled 2 6,pooled 3 6] = [6,2,2] ∧
    payments live [individual 1 6,individual 2 6,individual 3 6] = [4,4,4] := by
  decide

-- Mix two distributions with marginal claim probability 1/3 per client.
-- X parts pick exactly one uniformly. Y parts pick everyone one third
-- of the time and nobody otherwise. Multiply both expectations by
-- 3*(X+Y). This is an illustration, not a measured frequency.
theorem breakEven (x y : Nat) :
    3*6*x + 10*y ≥ 3*4*x + 12*y ↔ y ≤ 3*x := by omega

end Bitaid.Resilience
