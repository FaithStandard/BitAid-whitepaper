# Who gets the unused balance?

[Draft §3.6](https://github.com/FaithStandard/BitAid-whitepaper/blob/fc52b0fce80dcb3aed2ce52260a3e8614a4a210b/ai/bitaid_v6_specification.md#L238-L246) reserves funding separately by package and pot. Ordinary settlement returns unused funds to their source or leaves them undrawn. [Draft §11.4.1](https://github.com/FaithStandard/BitAid-whitepaper/blob/fc52b0fce80dcb3aed2ce52260a3e8614a4a210b/ai/bitaid_v6_specification.md#L1122) groups identical permitted recipients, rounds with unused balance last on ties, then draws in priority order and fills seats in canonical order.

## Three tests for a settlement implementation

1. **Rounding across sources.** Take one package, one pot and two unrestricted sources of 1,001 sats each. Both seats earn exactly 1,001. In canonical order the caller pays seat 0 and the next source pays seat 1. The pinned [proportional draw](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-core/src/packages.rs#L2062-L2099) gives each seat 500½ from each source. [Per-source rounding](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-core/src/packages.rs#L2252-L2304) awards both ties to seat 0. Totals become **1,002 and 1,000**. This differs from §11.4.1 even without dust.
2. **Shared rounding across packages.** Package A has 1,001 sats, half earned by seat 1 and half unused. Seat 1 gets 501 alone. Add package B with the same source and pot type, half earned by seat 0 and half unused. The shared vector is now [500½, 500½, 1,001]. Seat 1 gets **500**. Thus isolation of exact draws does not imply isolation of integer payouts. This matters when recipient sets differ. When permitted recipients coincide, §11.4.1 itself calls for aggregation. The fixture supplies shares directly and does not establish which restrictions a ballot enforces.
3. **Small refund.** With distinct scripts, a responder owed 671 and a source owed 329 become **1,000 and 0**. At 670 and 330 both amounts survive. The [reward builder](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/settle.rs#L1014-L1065) appends the refund to the right script before [merging dust](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-core/src/payouts.rs#L116-L147). A later payment to that refund script cannot restore the lost amount. The Lean example also compares combining first with consolidating first. No relay assumption is needed to observe the transfer in memory.

These examples exercise arithmetic boundaries. They do not establish that a live node accepts a particular offer, signs it or broadcasts it.

## Proof scope

[Sources.lean](Sources.lean) treats the eligible reservation order, script mapping, seat order and recipient grouping as inputs.

- For arbitrary lists, each reservation retains its identity and its draw plus refund equals its cap. Total draw is the lesser of demand and capacity. Each suffix sees demand minus all earlier capacity. The model exposes capped draws on insufficient funding. The Rust helper rejects that case, as checked separately.
- Inserting other package or pot reservations anywhere and changing other demands preserves the selected ledger. This assumes distinct backing and fixed local terms. It does not check outpoints or prevent double promises.
- For a funded list of integer awards, the canonical allocation matrix has exactly the required source totals and seat totals. Its input is already rounded. Use one matrix per eligible group. The proportional Rust path is a separate calculation.
- Combining by script preserves all amounts including aliases. A separate refund script gets exactly its own unused balance. For the indexed payout model from [SeatOrder.lean](SeatOrder.lean), every script receiving value before the final dust pass has a positive-weight seat or a positive refund. This assumes positive weight sum. It does not authenticate the destination map. The SP1 reward builder receives amounts directly.
- After putting the winning script first, script amounts survive consolidation if every other combined amount reaches the cutoff. Check this at **each** merge. The model uses natural numbers and one common unit per ledger. It does not prove fixed-width arithmetic, script decoding, output order, special §11–12 dispositions or transaction validity.

## Reproduce

Run the [complete checks](README.md) and then run the following with a native Rust compiler and the unmodified prototype checkout at a2df002f63b093ad6cd1ba2a704265cbac4ca439.

    python source_checks.py /path/to/Bitaid-prototype

[source_checks.py](source_checks.py) verifies the hashes of packages.rs, payouts.rs and settle.rs. It extracts fraction arithmetic, allocation, rounding, the reward loop and merge_outputs. Small stand-ins supply script IDs, the already selected refund destination and seat amounts. The harness recreates the two accumulation patterns from settle_multi_source. It compares 192 half-sat funding cases, 2,058 reward cases including aliases and ties, and the two rounding witnesses. Agreement on a discrepancy reproduces it. It does not certify conformance. The bounty loop and final cooperative merge are outside this harness.
