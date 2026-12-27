# How many times can a review start over?

[§10.3 at #88](https://github.com/FaithStandard/BitAid-whitepaper/blob/b5107fc29d7d7fefb90723506f61dd263fb156d6/bitaid_v6_specification.html#L655-L666) explicitly allows a new flag after unanimous preliminary clearance. A shortage of reviewers, an outage or a missing vote leaves the existing review pending. A competing flag cannot replace it. A new review never reopens settled pots or recreates released collateral.

**Recommendation for discussion.** Give a fresh funded attempt after a unanimous opening clearance its own identifier. Keep pending replacements in the same attempt. Decide explicitly whether an expanded review that upholds a verdict ends further private attempts on the same record. I would end them there. This would leave scheduled and mandatory reviews separate. The model tests that narrower reading. The proposal does not change the specification.

## Why this matters

Assume one binary fault disagreement, independent uniform orders with a fixed eligible population, all seats served, and immediate funding of every permitted retry. Each row gives the probability of at least one reversal. Ten is a sensitivity example, not a protocol limit.

| Eligible | Support reversal | One attempt | Up to ten, retry only after unanimous opening clearance | Up to ten, hypothetical retry after any loss |
|---:|---:|---:|---:|---:|
| 28 | 16 | 3.48555% | 3.73648% | 29.86688% |
| 197 | 102 | 0.00976049% | 0.01097055% | 0.09756203% |
| 997 | 510 | 0.130004% | 0.147094% | 1.292465% |

For the middle row, three upholders are drawn with probability C(95,3)/C(197,3). Most attempts therefore expand. Under the narrow reading, expansion ends the sequence regardless of outcome. This is why a ten-attempt allowance yields only 1.124 expected funded attempts.

Let p be the one-attempt reversal probability and q the probability of unanimous preliminary clearance. The narrow result is p times the sum of 1, q, …, q^(n−1), bounded by p/(1−q) when q < 1. The broad comparison is 1−(1−p)^n. [Retries.lean](Retries.lean) proves the finite recurrence, telescoping identity and bound as integer counts on a common denominator. [retry_checks.py](retry_checks.py) supplies the probabilities from the exact draw model. Changes in eligibility, prior reviewer exclusions across attempts, coordinated abstention, late evidence, nonuniform draws and funding limits can change these quantities. These are conditional review outcomes, not estimates of fraud or personal expulsion.

## What another attempt costs

[Flags.lean](Flags.lean) uses production sizing. A flag commits 27F to 270F, where F is the base fee. A full-size budget clearing at three served seats pays 9F to reviewers and 261F to cleared targets. With eligible recipients the flagger loses 270F. A later successful flag of the same size can return at most 540F including its own money. Across both attempts the same payer can at best break even before outside costs.

That conclusion needs a full first loss and a second budget no larger than the first. The expected-return bound additionally assumes the same payer, fixed stake, full-cost losses and a binary direction dispute. It excludes side benefits and shared ownership. Available funds in the model are net of competing obligations. For a directional win the unused budget returns separately. Recovering a full stake as profit requires the seized funds available to this claimant to cover both served fees and the reward.

## Two implementation checks

The pinned [Rust replay](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb.rs#L3927-L3966) accepts the first qualifying payment while the budget is empty. The later payment goes to unused flags. The quote path also refuses when a budget already exists. The isolated fixture passes the second payment alone, then both, with height gaps of one and 4,980 blocks. Selection does not depend on elapsed time. The selection helper has no prior-clearance input. Replay calls it before reconstructing review stages. The test does not execute a completed on-chain review. Confirm the full history and indexing behavior before changing the node.

The [clearance allocator](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb.rs#L3753-L3788) gives the remainder back to the flagger when the cleared-target list is empty. The fixture confirms this branch with a supplied empty list. Whether a valid live review can reach it needs a separate test. If it can, the full-loss assumption fails. Specify the destination explicitly before relying on the economic bound for such cases.

**Acceptance test for the node.** Replay valid payment A, competing payment B during A, unanimous preliminary clearance of A, then valid payment C. B should remain refundable. C should open a new attempt. A late declaration from A must not clear C. Repeat after restart and with the clearance removed by chain replay. Derive attempt identity from anchored data and bind draws, votes, budgets, payouts and declarations to it. The Lean state machine models already validated events and a logical attempt number. It does not validate the anchoring or choose a wire format.

## Run

Use the [standard runner](README.md#reproduce) for Lean. For the eight synthetic Rust fixtures use the same Rust, Node and Python setup as compare.py.

    python retry_checks.py DIRECTORY_CONTAINING_PINNED_ARB_RS

The script checks the source hash and extracts the original selection, budget and allocation functions. It supplies simulated records, registration, payouts and chain state. Rust uses its reduced prototype schedule. The probability table and 270F example use the production schedule.
