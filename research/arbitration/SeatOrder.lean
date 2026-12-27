import Dust

namespace Bitaid.Payout

def ahead (score : Row → Nat) (a b : Row) : Prop :=
  score a > score b ∨ (score a = score b ∧ a.1 ≤ b.1)

def beforeRow (score : Row → Nat) (a b : Row) :=
  decide (score a > score b ∨ (score a = score b ∧ a.1 ≤ b.1))

theorem insert_sorted (s : Row → Nat) (x : Row) (xs : List Row)
    (h : xs.Pairwise (ahead s)) :
    (insertRow (beforeRow s) x xs).Pairwise (ahead s) := by
  induction xs with
  | nil => simp [insertRow]
  | cons y ys ih =>
    obtain ⟨hy, ht⟩ := List.pairwise_cons.mp h
    rw [insertRow]
    split <;> rename_i cmp
    · refine List.pairwise_cons.mpr ⟨?_, h⟩
      intro z hz
      simp [beforeRow] at cmp
      rcases List.mem_cons.mp hz with rfl | hz
      · exact cmp
      · have := hy z hz
        unfold ahead at *
        omega
    · refine List.pairwise_cons.mpr ⟨?_, ih ht⟩
      intro z hz
      have hm := (insert_perm (beforeRow s) x ys).mem_iff.mp hz
      rcases List.mem_cons.mp hm with rfl | hm
      · simp [beforeRow] at cmp
        unfold ahead
        omega
      · exact hy z hm

theorem ordered (s : Row → Nat) (xs : List Row) :
    (order (beforeRow s) xs).Pairwise (ahead s) := by
  induction xs with
  | nil => exact List.Pairwise.nil
  | cons x xs ih => exact insert_sorted s x _ ih

theorem ranked_order (v d : Nat) (xs : List Row) :
    (ranked v d xs).Pairwise (ahead (fun p => p.2 % d)) :=
  ordered (fun p => p.2 % d) (xs.map fun (p : Row) => (p.1, v * p.2))

theorem zero_tail (d : Nat) (xs : List Row) (h : ∀ p ∈ xs, p.2 % d = 0) :
    residue d xs = 0 := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [List.forall_mem_cons] at h
    have := ih h.2
    simp [residue, h.1] at this ⊢
    exact this

theorem bonus_requires_fraction (d k : Nat) (x : Row) (xs : List Row)
    (hd : 0 < d) (hk : 0 < k) (budget : d * k ≤ residue d (x :: xs))
    (h : (x :: xs).Pairwise (ahead (fun p => p.2 % d))) :
    0 < x.2 % d := by
  apply Classical.byContradiction
  intro hn
  have hz : x.2 % d = 0 := by omega
  have he : residue d xs = 0 := by
    apply zero_tail
    intro p hp
    have hi := (List.pairwise_cons.mp h).1 p hp
    simp [ahead, hz] at hi
    omega
  have := Nat.mul_pos hd hk
  simp only [residue, List.map_cons, List.sum_cons] at he budget
  omega

theorem positive_origin (d k : Nat) (xs : List Row)
    (hd : 0 < d) (budget : d * k ≤ residue d xs)
    (h : xs.Pairwise (ahead (fun p => p.2 % d))) :
    ∀ p ∈ distribute d k xs, 0 < p.2 → ∃ q ∈ xs, q.1 = p.1 ∧ 0 < q.2 := by
  induction xs generalizing k with
  | nil => simp [distribute]
  | cons x xs ih =>
    intro p hp pos
    rw [distribute, List.mem_cons] at hp
    rcases hp with rfl | hm
    · refine ⟨x, by simp, rfl, ?_⟩
      apply Classical.byContradiction
      intro hn
      have hx : x.2 = 0 := by omega
      by_cases hk : 0 < k
      · have := bonus_requires_fraction d k x xs hd hk budget h
        simp [hx] at this
      · simp [hx, hk] at pos
    · have rem : d * (k-1) ≤ residue d xs := by
        have := Nat.mod_lt x.2 hd
        rw [Nat.mul_sub, Nat.mul_one]
        simp only [residue, List.map_cons, List.sum_cons] at *
        omega
      obtain ⟨q, hq, hop⟩ := ih (k-1) rem (List.pairwise_cons.mp h).2 p hm pos
      exact ⟨q, List.mem_cons_of_mem _ hq, hop⟩

theorem split_origin (v : Nat) (xs : List Row) (hd : 0 < total xs) :
    ∀ p ∈ splitPot v xs, 0 < p.2 → ∃ q ∈ xs, q.1 = p.1 ∧ 0 < q.2 := by
  intro p hp pos
  let d := total xs
  let ys := ranked v d xs
  have eq : d * v = d * floors d ys + residue d ys := by
    rw [← decompose, ranked_total, Nat.mul_comm d v]
  have budget : d * (v - floors d ys) ≤ residue d ys := by
    rw [Nat.mul_sub]
    omega
  obtain ⟨q,hq,hi,hpos⟩ := positive_origin d _ ys hd budget (ranked_order v d xs) p hp pos
  unfold ys ranked at hq
  rw [(order_perm _ _).mem_iff] at hq
  obtain ⟨r, hr, rfl⟩ := List.mem_map.mp hq
  refine ⟨r, hr, hi, ?_⟩
  exact Nat.pos_of_mul_pos_left hpos

theorem retained_member (cut : Nat) (xs : List Row) :
    ∀ p ∈ (collectSmall cut xs).2, p ∈ xs := by
  induction xs with
  | nil => simp [collectSmall]
  | cons x xs ih =>
    intro p hp
    simp only [collectSmall] at hp
    split at hp
    · exact List.mem_cons_of_mem _ (ih p hp)
    · rcases List.mem_cons.mp hp with rfl | hm
      · exact List.mem_cons_self
      · exact List.mem_cons_of_mem _ (ih p hm)

theorem consolidate_origin (cut : Nat) (xs : List Row) (h : xs.Pairwise (ahead Prod.snd)) :
    ∀ p ∈ consolidate cut xs, 0 < p.2 → ∃ q ∈ xs, q.1 = p.1 ∧ 0 < q.2 := by
  cases xs with
  | nil => simp [consolidate]
  | cons x xs =>
    intro p hp pos
    rw [consolidate, List.mem_cons] at hp
    rcases hp with rfl | hm
    · refine ⟨x, by simp, rfl, ?_⟩
      by_cases hx : 0 < x.2
      · exact hx
      have hz : total xs = 0 := by
        have hall := (List.pairwise_cons.mp h).1
        clear h pos
        induction xs with
        | nil => rfl
        | cons y ys ih =>
          rw [List.forall_mem_cons] at hall
          have hy := hall.1
          have ht := ih hall.2
          simp only [ahead, total, List.map_cons, List.sum_cons] at hy ht ⊢
          omega
      have := collected cut xs
      simp only at pos
      omega
    · exact ⟨p, List.mem_cons_of_mem _ (retained_member cut xs p hm), rfl, pos⟩

theorem pay_origin (v cut : Nat) (xs : List Row) (hd : 0 < total xs) :
    ∀ p ∈ pay v cut xs, 0 < p.2 → ∃ q ∈ xs, q.1 = p.1 ∧ 0 < q.2 := by
  intro p hp pos
  obtain ⟨r, hr, hi, hrp⟩ := consolidate_origin cut _ (ordered Prod.snd (splitPot v xs)) p hp pos
  obtain ⟨q,hq,hid,hqp⟩ := split_origin v xs hd r ((order_perm _ _).mem_iff.mp hr) hrp
  exact ⟨q,hq,hid.trans hi,hqp⟩

theorem minimum_output (v cut : Nat) (xs : List Row) (hd : 0 < total xs)
    (hv : cut ≤ v) : ∀ p ∈ pay v cut xs, cut ≤ p.2 := by
  let ys := order (beforeRow Prod.snd) (splitPot v xs)
  have ht : total ys = v := by
    unfold ys
    rw [perm_total (order_perm _ _), conserved _ _ hd]
  have hs : ys.Pairwise (ahead Prod.snd) := ordered _ _
  change ∀ p ∈ consolidate cut ys, cut ≤ p.2
  clear_value ys
  cases ys with
  | nil => simp [consolidate]
  | cons x zs =>
    intro p hp
    rw [consolidate, List.mem_cons] at hp
    rcases hp with rfl | hm
    · simp only
      cases he : (collectSmall cut zs).2 with
      | nil =>
        have hc := collected cut zs
        rw [he] at hc
        simp only [total, List.map_cons, List.sum_cons, List.map_nil, List.sum_nil] at hc ht
        omega
      | cons q qs =>
        have mem : q ∈ (collectSmall cut zs).2 := by simp [he]
        have hq := retained cut zs q mem
        have hx := (List.pairwise_cons.mp hs).1 q (retained_member cut zs q mem)
        unfold ahead at hx
        omega
    · exact retained cut zs p hm

theorem distribute_ids (d k : Nat) (xs : List Row) :
    (distribute d k xs).map Prod.fst = xs.map Prod.fst := by
  induction xs generalizing k with
  | nil => rfl
  | cons x xs ih => simp [distribute, ih]

theorem split_ids (v : Nat) (xs : List Row) :
    ((splitPot v xs).map Prod.fst).Perm (xs.map Prod.fst) := by
  unfold splitPot
  simp only [distribute_ids, ranked]
  apply List.Perm.trans ((order_perm _ _).map Prod.fst)
  simp [List.map_map, Function.comp_def]

theorem retained_sublist (cut : Nat) (xs : List Row) :
    (collectSmall cut xs).2.Sublist xs := by
  induction xs with
  | nil => exact List.Sublist.slnil
  | cons x xs ih =>
    simp only [collectSmall]
    split
    · exact ih.cons _
    · exact ih.cons₂ _

theorem unique_output (v cut : Nat) (xs : List Row) (h : (xs.map Prod.fst).Nodup) :
    ((pay v cut xs).map Prod.fst).Nodup := by
  let ys := order (beforeRow Prod.snd) (splitPot v xs)
  have hp : (ys.map Prod.fst).Perm (xs.map Prod.fst) :=
    ((order_perm _ _).map Prod.fst).trans (split_ids v xs)
  have hu := hp.nodup_iff.mpr h
  change ((consolidate cut ys).map Prod.fst).Nodup
  clear_value ys
  cases ys with
  | nil => exact List.nodup_nil
  | cons x zs =>
    exact hu.sublist (((retained_sublist cut zs).map Prod.fst).cons₂ x.1)

end Bitaid.Payout
