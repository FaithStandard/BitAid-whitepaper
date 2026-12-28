# Where each satoshi goes

For any pot and any list of nonnegative weights with positive sum, the Lean model distributes the entire amount. Consolidating outputs below the cutoff preserves that total. The amount a particular seat receives can still fall as the pot grows.

| Pot in sats | Weight 5 | Weight 3 | Weight 1 |
| ---: | ---: | ---: | ---: |
| 3,604 | 2,002 | 1,201 | 401 |
| 3,605 | 2,003 | 1,202 | 400 |

At 3,604 the remainders in ninths are 2, 3 and 4. The last seat gets the one spare satoshi. At 3,605 they are 7, 6 and 5. Two sats remain and the first two seats each get one. All six amounts clear the 330-sat cutoff. This is a rounding effect even with unchanged weights. Compare actual allocations when testing two pot sizes. Requiring every seat to gain or stay level would reject a valid result.

## What Lean establishes

[Payout.lean](Payout.lean) multiplies the pot by each weight and sorts the products by descending remainder, with lower destination indices first on ties. The sum of the products equals the pot times total weight. Dividing by total weight leaves enough rows to distribute every spare satoshi in a single pass. Each distributed row receives its floor or one more satoshi. This bound applies before consolidation.

[Dust.lean](Dust.lean) places the largest rounded amount first, again favoring the lower index on ties. It adds the other subthreshold amounts to that first row. Every retained secondary output reaches the cutoff. The first can still be below it if the entire pot is too small. For weights 2 and 1, a 988-sat pot produces a single 988-sat output. At 989 the second seat reaches 330 and the first receives 659. This changes recipients while preserving the total.

## Can a seat with no award collect a payment?

[SeatOrder.lean](SeatOrder.lean) checks both sorts for arbitrary lists. Each earlier row has a higher score or the same score and a lower or equal destination index. The first sort scores the fractional remainder. The second scores the rounded amount.

Why can't rounding pay a zero-weight seat? Once the next remainder is zero, every remaining remainder must also be zero. At each step the sum of those remaining remainders must still cover every unallocated satoshi times the denominator. So the spare satoshis have already run out. Consolidation also cannot promote a zero allocation into a positive payment because it adds to the largest rounded amount, which could be zero only if all shares were zero.

| Guarantee in the Lean model | Assumption |
| --- | --- |
| Every positive output has a positive-weight input with that index | Total weight is positive |
| Each input index occurs exactly as often after rounding | Before consolidation |
| At most one final output per index | Input indices are unique |
| Every final output reaches the cutoff | Positive total weight and pot at least the cutoff |

The proofs use natural numbers. The index represents a position in the destination list. Two positions can point to the same Bitcoin script. These results leave the caller of the helper responsible for binding each position to the correct recipient, ordering seats canonically and supplying valid weights. In particular, Rust substitutes equal weights when all weights are zero or the list lengths disagree. The positive-weight guarantee does not apply to the original inputs in that fallback.

## Reproduce the comparison

Run the standard [Lean checks](README.md) and then, from this directory, run

```sh
python payout_checks.py /path/to/directory/containing/payouts.rs
```

Use the toolchain for [compare.py](compare.py) with Node and Rust's wasm32-unknown-unknown target. The script checks the pinned file digest and extracts DUST and exact_outputs from prototype revision [acd2b45](https://github.com/FaithStandard/Bitaid-prototype/commit/acd2b453476606cc050baeb6715a06acd9e766b5). It substitutes numeric destination IDs for scripts and compares amounts by ID, treating absence as zero. The Rust wrapper also checks each actual output for a positive amount and weight, a unique in-range index, and the minimum size when the pot reaches 330. Sixteen pot sizes times 215 three-seat weight combinations (0 through 5, excluding all zero) gave 3,440 matches. The two-seat cutoff test uses a zero-weight third seat in the comparison.

This checks the exact-output helper in isolation. It normalizes by the sum of supplied weights. A return to a funder must be represented in the allocation or handled upstream. The comparison excludes malformed lengths, empty destinations and the all-zero fallback. It does not check transaction serialization, output order, relay, the pre-signed bucket route, or whether the originating ballot selected the right weights.
