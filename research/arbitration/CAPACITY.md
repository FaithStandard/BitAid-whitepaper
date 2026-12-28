# How many cases can an arbitrator carry?

[§10.2 at #90](https://github.com/FaithStandard/BitAid-whitepaper/blob/fd0450f0a306d78df75659aa6879e7b765f6d2c4/bitaid_v6_specification.html#L622-L636) distinguishes the entry bond from the case unit. The entry bond supports membership and entry-level liabilities. Each simultaneous arbitration seat needs a dedicated unit, including a new seat on an overlapping appeal. The [no-show capacity test](RECOVERY.md) concerns review duties against the entry bond. Passing that test does not fund an arbitration seat.

## A worked example

Assume the ordinary 0.1 BTC entry floor, no premium and no sponsor. Each of three cases can direct 0.015 BTC. Assume the maximum ordinary penalty is no greater than 0.03 BTC. Each unit then needs 0.03 BTC. Three simultaneous seats require at least 0.09 BTC in dedicated units alongside the 0.1 BTC entry bond, or 0.19 BTC before transaction costs and other commitments. The same operator still has one slot in a draw. Eligibility, labor and availability can further limit work.

Consider the last two seats. A wallet can have 0.06 BTC available in several ways.

| Free outputs under the appropriate script | Can serve both immediately by amount? |
|---|---|
| 0.03 + 0.03 | Yes |
| 0.04 + 0.02 | No. Only one output reaches 0.03. |
| 0.06 | No. One output supplies one seat. |

A payment to the same address creates a separate output. The [prototype verifier](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb.rs#L1346-L1375) checks a specific outpoint, value, script and forfeiture signatures. Preparing units requires the right output structure and authorization. The example assumes no splitting, change reuse or new funding during allocation.

**Useful wallet behavior.** Show free, eligible units by size, reservations, locked units and any shortage in a requested set of seats. A summed balance alone can overstate capacity. [Capacity.lean](Capacity.lean) proves that a set fits exactly when at every amount threshold there are at least as many qualifying outputs as seats requiring that amount or more. Pairing largest to largest succeeds whenever any pairing does. This tests a fixed set of seats after all units have passed the same non-amount eligibility checks. Different sponsor, conflict, expiration or script restrictions would need separate matching constraints.

## What an external loan changes

A loan outside the protocol can supply cash to prepare a unit. The exercise assumes no lender power to withdraw, intercept, reuse or shorten the lock. A fixed loan maturity cannot force the protocol to release funds. Formal supplemental underwriting remains subject to §10.2, including conflicts, dedicated backing and the default personal fraction. This analysis grants no new eligibility.

[Funding.lean](Funding.lean) computes the least cash reserve for a given sequence of inflows and repayment deadlines. Work backwards. At every deadline add the amount due to the reserve needed afterward, subtract cash already spendable by that deadline, and floor the result at zero. The initial reserve is both sufficient and necessary under that cash-flow sequence. If 0.03 BTC is due and the only incoming 0.03 BTC arrives one block late, the operator needs 0.03 BTC elsewhere on the due date. Fees and interest can be included in the cash due. This does not predict actual release times.

Pending reviews can delay release. [The prototype](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb.rs#L2845-L2876) has a specific exception for a random review short of reviewers. A seat can still have other liabilities. A release permitted by replay is not yet a spendable receipt.

## Who bears a seizure?

Consider a 20-unit stake on a ruling that can direct 10. The operator supplied 1 and borrowed 19. Assume the operator absorbs the first loss, both contracts have identical noncontingent costs, and the full 20 is seized.

| External arrangement | Operator loss | Lender loss | Protocol can seize |
|---|---:|---:|---:|
| All 19 collectible from the operator after seizure | 20 | 0 | 20 |
| Only 5 collectible | 6 | 14 | 20 |
| Nothing else collectible | 1 | 19 | 20 |

The model uses actual collectibility. A written promise alone does not establish that the operator can pay it. Other losses such as labor, reputation, future income or entry-bond penalties are outside this calculation.

[FundingTrust.lean](FundingTrust.lean) checks which facts follow from a fixed verified seating receipt. The amount, exposure, maximum penalty multiplier and fee determine whether the unit met the numerical floor at acceptance. The same receipt is consistent with different private borrowing terms, so even an unrestricted verifier of those fields cannot establish that the operator personally bears twice the ruling exposure. A third party might possess additional evidence. The proof does not estimate how frequent any financing arrangement is.

**Implication for later wording.** Report collateral collectible by the protocol separately from the operator's net economic exposure. Keep deterrence estimates conditional on who actually bears the loss. The current §10.2 already qualifies the personal-capital assumption. These findings do not require a loan market, an identity check or a ban on outside financing.

## Reproduce

Run the [ordinary proof runner](README.md#reproduce). With the Rust and Node tooling for compare.py, also run the following against the same pinned prototype file.

    python capacity_checks.py DIRECTORY_CONTAINING_PINNED_ARB_RS

The script compares Lean with the extracted Rust unit_value function on 20,493 input combinations in the non-overflow range. It checks descending matching against exhaustive permutations for 4,900 pairs of small output and demand lists. It compares minimum reserves with forward cash deficits for 4,096 three-event histories. These tests do not run the node, validate loan contracts or prove that independent nodes agree on every outstanding reservation.
