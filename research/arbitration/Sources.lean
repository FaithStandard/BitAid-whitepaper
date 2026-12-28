import SeatOrder

namespace Bitaid.Sources
open Bitaid.Payout

-- One common unit per invocation (e.g. half-sats). Ordered eligible reservations only.
structure Reservation where
  source : Nat
  script : Nat
  cap : Nat
  deriving DecidableEq, Repr

structure Entry where
  owner : Reservation
  drawn : Nat
  refund : Nat
  deriving DecidableEq, Repr

def ledger : Nat → List Reservation → List Entry
  | _, [] => []
  | n, r :: rs =>
    ⟨r, min n r.cap, r.cap - min n r.cap⟩ :: ledger (n - min n r.cap) rs

def capacity (rs : List Reservation) := (rs.map Reservation.cap).sum

theorem balance (n : Nat) (rs : List Reservation) :
    (ledger n rs).map Entry.owner = rs ∧
    (∀ e ∈ ledger n rs, e.drawn + e.refund = e.owner.cap) ∧
    ((ledger n rs).map Entry.drawn).sum = min n (capacity rs) ∧
    ((ledger n rs).map Entry.refund).sum = capacity rs - n := by
  induction rs generalizing n with
  | nil => simp [ledger, capacity]
  | cons r rs ih =>
    obtain ⟨a,b,c,d⟩ := ih (n - min n r.cap)
    simp only [ledger, List.map_cons, List.sum_cons, List.forall_mem_cons, a, c, d]
    unfold capacity at *
    simp only [List.map_cons, List.sum_cons]
    refine ⟨trivial, ⟨?_, b⟩, ?_, ?_⟩ <;> omega

-- At an arbitrary position only earlier caps can reduce demand.
theorem priority (n : Nat) (pre post : List Reservation) :
    ledger n (pre ++ post) = ledger n pre ++ ledger (n - capacity pre) post := by
  induction pre generalizing n with
  | nil => simp [ledger, capacity]
  | cons r rs ih =>
    simp only [List.cons_append, ledger, ih]
    have h : n - min n r.cap - capacity rs = n - capacity (r :: rs) := by
      simp only [capacity, List.map_cons, List.sum_cons]
      omega
    rw [h]

-- A batch may have several entries with the same source, but never shared reservations.
abbrev Scope := Nat × Bool -- package and bounty/reward
abbrev Batch := List (Scope × Reservation)

def localLedger (k : Scope) (earned : Scope → Nat) (xs : Batch) :=
  ledger (earned k) ((xs.filter fun x => x.1 == k).map Prod.snd)

theorem isolated (k : Scope) (f g : Scope → Nat) (xs ys foreign : Batch)
    (same : f k = g k) (other : ∀ x ∈ foreign, x.1 ≠ k) :
    localLedger k g (xs ++ foreign ++ ys) = localLedger k f (xs ++ ys) := by
  have empty : (foreign.filter fun x => x.1 == k) = [] := by
    apply List.filter_eq_nil_iff.mpr
    intro x hx
    simp [other x hx]
  simp [localLedger, List.filter_append, empty, same]

-- First-seen script order, as in payouts::merge_outputs before the dust pass.
def credit (p : Row) : List Row → List Row
  | [] => [p]
  | x :: xs => if p.1 = x.1 then (x.1, x.2 + p.2) :: xs else x :: credit p xs

def combine (xs : List Row) :=
  xs.foldl (fun acc p => if p.2 = 0 then acc else credit p acc) []

theorem credit_amount (p : Row) (xs : List Row) (s : Nat) :
    amount (credit p xs) s = amount xs s + (if p.1 = s then p.2 else 0) := by
  induction xs with
  | nil => simp [credit, amount, total, List.filter_cons]; split <;> simp_all
  | cons x xs ih =>
    simp only [credit]
    split <;> simp only [amount, total, List.filter_cons, beq_iff_eq] at *
    all_goals by_cases hx : x.1 = s <;> by_cases hp : p.1 = s <;> simp_all <;> omega

theorem combine_amount (xs : List Row) (s : Nat) :
    amount (combine xs) s = amount xs s := by
  suffices ∀ acc, amount (xs.foldl (fun acc p => if p.2 = 0 then acc else credit p acc) acc) s =
      amount acc s + amount xs s by
    simpa [combine, amount, total] using this []
  induction xs with
  | nil => simp [amount, total]
  | cons p ps ih =>
    intro acc
    rw [List.foldl_cons, ih]
    split <;> try rw [credit_amount]
    all_goals simp only [amount, total, List.filter_cons, beq_iff_eq]
    all_goals by_cases hp : p.1 = s <;> simp_all <;> omega

def route (dest : Nat → Nat) (seats : List Row) (script refund : Nat) :=
  combine (seats.map (fun p => (dest p.1, p.2)) ++ [(script, refund)])

-- Even with aliasing, a script gets exactly its own seats plus its own refund.
theorem routed (dest : Nat → Nat) (seats : List Row) (script refund s : Nat) :
    amount (route dest seats script refund) s =
      total (seats.filter fun p => dest p.1 == s) + (if script = s then refund else 0) := by
  unfold route
  rw [combine_amount]
  simp only [amount, total, List.filter_append, List.map_append, List.sum_append,
    List.filter_map, List.map_map, Function.comp_def, List.filter_cons, beq_iff_eq]
  split <;> simp

theorem no_dust (cut : Nat) (xs : List Row) (h : ∀ p ∈ xs, cut ≤ p.2) :
    collectSmall cut xs = (0, xs) := by
  induction xs with
  | nil => rfl
  | cons p ps ih =>
    simp only [List.forall_mem_cons] at h
    simp [collectSmall, ih h.2, Nat.not_lt.mpr h.1]

-- Amounts ignore output order. Put the winner first for consolidate.
theorem safe_close (dest : Nat → Nat) (seats : List Row) (script refund s cut : Nat)
    (winner : Row) (rest : List Row)
    (perm : (winner :: rest).Perm (route dest seats script refund))
    (safe : ∀ p ∈ rest, cut ≤ p.2) :
    amount (consolidate cut (winner :: rest)) s =
      total (seats.filter fun p => dest p.1 == s) + (if script = s then refund else 0) := by
  rw [← routed, consolidate, no_dust cut rest safe]
  exact perm_total (perm.filter _)

theorem refund_boundary :
    consolidate 330 (route (fun _ => 7) [(0,671)] 9 329) = [(7,1000)] ∧
    consolidate 330 (route (fun _ => 7) [(0,670)] 9 330) = [(7,670),(9,330)] ∧
    combine (consolidate 330 (route (fun _ => 7) [(0,671)] 9 329) ++ [(9,1000)]) ≠
      combine (route (fun _ => 7) [(0,671)] 9 329 ++ [(9,1000)]) := by
  decide

-- §11.4.1: consume rounded seat demands in canonical order from each successive draw.
def fill : Nat → List Nat → List Nat
  | _, [] => []
  | n, x :: xs => min n x :: fill (n - x) xs

def remaining : Nat → List Nat → List Nat
  | _, [] => []
  | n, x :: xs => (x - n) :: remaining (n - x) xs

theorem row_sum (n : Nat) (xs : List Nat) :
    (fill n xs).sum = min n xs.sum ∧ (remaining n xs).sum = xs.sum - n := by
  induction xs generalizing n with
  | nil => simp [fill, remaining]
  | cons x xs ih =>
    obtain ⟨a,b⟩ := ih (n-x)
    simp only [fill, remaining, List.sum_cons, a, b]
    omega

def matrix : List Nat → List Nat → List (List Nat)
  | [], _ => []
  | n :: ns, xs => fill n xs :: matrix ns (remaining n xs)

def column (i : Nat) (rows : List (List Nat)) :=
  (rows.map fun row => row[i]?.getD 0).sum

theorem seat_split (n i : Nat) (xs : List Nat) :
    (fill n xs)[i]?.getD 0 + (remaining n xs)[i]?.getD 0 = xs[i]?.getD 0 := by
  induction xs generalizing n i with
  | nil => simp [fill, remaining]
  | cons x xs ih =>
    cases i with
    | zero => simp [fill, remaining]; omega
    | succ j => exact ih (n-x) j

theorem margins (ns xs : List Nat) (h : ns.sum = xs.sum) :
    (matrix ns xs).map List.sum = ns ∧ ∀ i, column i (matrix ns xs) = xs[i]?.getD 0 := by
  induction ns generalizing xs with
  | nil =>
    simp only [List.sum_nil] at h
    refine ⟨rfl, fun i => ?_⟩
    have z : ∀ v ∈ xs, v = 0 := by
      clear i
      induction xs with
      | nil => simp
      | cons x xs ih =>
        simp only [List.sum_cons] at h
        exact List.forall_mem_cons.mpr ⟨by omega, ih (by omega)⟩
    simp only [matrix, column, List.map_nil, List.sum_nil]
    cases he : xs[i]? with
    | none => rfl
    | some v => exact (z v (List.mem_of_getElem? he)).symm
  | cons n ns ih =>
    simp only [List.sum_cons] at h
    obtain ⟨a,b⟩ := row_sum n xs
    obtain ⟨c,d⟩ := ih (remaining n xs) (by omega)
    constructor
    · simp only [matrix, List.map_cons, a, c, Nat.min_eq_left (show n ≤ xs.sum by omega)]
    · intro i
      change (fill n xs)[i]?.getD 0 + column i (matrix ns (remaining n xs)) = _
      rw [d, seat_split]

theorem canonical_close (rs : List Reservation) (xs : List Nat) (funded : xs.sum ≤ capacity rs) :
    let draws := (ledger xs.sum rs).map Entry.drawn
    (matrix draws xs).map List.sum = draws ∧
    ∀ i, column i (matrix draws xs) = xs[i]?.getD 0 := by
  apply margins
  rw [(balance xs.sum rs).2.2.1, Nat.min_eq_left funded]

-- Two equal, unrestricted sources. Rounding each proportional draw breaks seat totals.
theorem independent_rounding :
    matrix [1001,1001] [1001,1001] = [[1001,0],[0,1001]] ∧
    (let row := splitPot 1001 [(0,1),(1,1),(2,0)]
     amount row 0 * 2 = 1002 ∧ amount row 1 * 2 = 1000) := by
  decide

-- A distinct seat in a second package changes the original seat's rounded payment.
theorem shared_rounding :
    amount (splitPot 1001 [(0,0),(1,1001),(2,1001)]) 1 = 501 ∧
    amount (splitPot 2002 [(0,1001),(1,1001),(2,2002)]) 1 = 500 := by
  decide

-- Connect the index guarantee to the set of scripts that actually receive value.
theorem script_origin (v cut : Nat) (weights : List Row) (hd : 0 < total weights)
    (dest : Nat → Nat) (script refund s : Nat)
    (paid : 0 < amount (route dest (pay v cut weights) script refund) s) :
    (script = s ∧ 0 < refund) ∨ ∃ w ∈ weights, dest w.1 = s ∧ 0 < w.2 := by
  rw [routed] at paid
  by_cases h : script = s ∧ 0 < refund
  · exact Or.inl h
  right
  have zero : (if script = s then refund else 0) = 0 := by split <;> omega
  rw [zero, Nat.add_zero] at paid
  have pos : ∀ xs : List Row, 0 < total xs → ∃ p ∈ xs, 0 < p.2 := by
    intro xs
    induction xs with
    | nil => simp [total]
    | cons x xs ih =>
      intro hx
      by_cases good : 0 < x.2
      · exact ⟨x, by simp, good⟩
      have step : total (x :: xs) = x.2 + total xs := rfl
      obtain ⟨p,hp,hpos⟩ := ih (by omega)
      exact ⟨p, List.mem_cons_of_mem _ hp, hpos⟩
  obtain ⟨p,hp,hpos⟩ := pos _ paid
  obtain ⟨mem,eq⟩ := List.mem_filter.mp hp
  obtain ⟨w,hw,hi,positive⟩ := pay_origin v cut weights hd p mem hpos
  exact ⟨w, hw, by rw [hi]; exact beq_iff_eq.mp eq, positive⟩

-- The reservation at this position owns the unused balance, even after earlier draws.
theorem own_return (n : Nat) (pre post : List Reservation) (r : Reservation)
    (seats : List Row) (dest : Nat → Nat)
    (distinct : ∀ p ∈ seats, dest p.1 ≠ r.script) :
    ∃ e tail, ledger n (pre ++ r :: post) = ledger n pre ++ e :: tail ∧
      e.owner = r ∧ amount (route dest seats e.owner.script e.refund) r.script =
        r.cap - (n - capacity pre) := by
  rw [priority, ledger]
  refine ⟨_, _, rfl, rfl, ?_⟩
  have empty : (seats.filter fun p => dest p.1 == r.script) = [] := by
    apply List.filter_eq_nil_iff.mpr
    intro p hp
    simp [distinct p hp]
  rw [routed, empty]
  simp [total]
  omega

end Bitaid.Sources
