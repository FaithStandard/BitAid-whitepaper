# When can a shared buffer cover another claim?

The [previous portfolio study](PORTFOLIO.md) stopped at the first retirement of a shared input. This extension follows the change and compares two ways of ordering eligible insurer layers before acceptance. [§4](https://github.com/FaithStandard/BitAid-whitepaper/blob/3e25a381cc0526386eff7d61e4e8315782f847d2/bitaid_v6_specification.html#L399-L402) fixes the order of competing claims. No result here changes that order, promotes punitive authority, or moves the responder's personal bond ahead of insurer cover.

## Cash and current coverage

Suppose A can use 2 units of a 10-unit outpoint and B can use 8. These are conditional authorizations. The table shows capacity for new reliance, before fees.

| Event | Value awaiting or available for settlement | Newly available to A | Newly available to B |
|---|---:|---:|---:|
| Original authorizations | 10 | 2 | 8 |
| A reserves a payment of 2 | 10 | 0 | 0 |
| Payment confirms and creates change | 8 | 0 | 0 |
| An old authorization for B is replayed | 8 | 0 | 0 |
| A fresh authorization for B permits up to 10 | 8 | 0 | 8 |

[Renewal.lean](Renewal.lean) proves conservation of remaining value plus confirmed draws across arbitrary histories, reservation exclusivity, rejection of stale versions, and customer-specific renewal bounded by the remaining amount. It connects the modeled amount and the absence of punitive authority to the existing §4 planner. A pending spend suspends new reliance. It does not resolve other claims as losses.

This model follows a single chain of confirmed change outputs. Each version identifies a different validated outpoint. It assumes correct event identities, signatures, commitment order and approved limits. It omits reorgs, cancellation, external contributions, splitting, fees and withdrawals. If the insurer contributes new capital, that needs a separately validated source. An insurer need not renew on any fixed timetable.

## Which insurer layer should go first?

[Priority.lean](Priority.lean) proves a conditional rule for separate incidents between renewals. Assume one common input plus a separate dedicated input for each claim. No other claim in the sequence can use that dedicated input. The authorized amounts and eligibility stay fixed. For any claim amounts, claim order and initial mix of the two priorities, drawing dedicated insurer funds first for every claim weakly improves every claimant's insurance payment. Some payments can stay equal.

The reason is simple. Either order can pay the same amount to the current claimant from the two available layers. Starting with the dedicated input sometimes avoids a shared spend entirely. If the current claim still needs the shared input, both orders would consume it. The proof compares the next state at every step and checks the per-step rule against the §4 planner.

**Where the rule stops working.** A first claim for 2 can use an 8-unit dedicated input or a 2-unit shared input. A second claim for 8 by the same customer can use only the dedicated input. Without renewal, dedicated first pays 2 then 0. Shared first pays 2 then 8. In this example the dedicated input could serve a later claim, which violates the theorem's premise. A protocol-wide priority mandate would lose that distinction.

## Why faster renewal alone can be misleading

Use a separate timing example. At time 0 a previous payment has left 8 units of change awaiting renewed authorizations. A claim for 2 at time 3 has its own independent 2-unit backup. A claim for 6 at time 4 has none. Both are authorized for the common layer whenever it is live. A renewal due at the same time as a new claim is effective first. A shared payment confirms in its time step and restarts the delay.

| Fixed delay after each shared payment | Source used at time 3 | Shared layer at time 4 | Paid at time 4 |
|---|---|---|---:|
| 2, shared first | Shared, restored at 2 | Next renewal due at 5 | 0 |
| 4, shared first | Dedicated backup | Restored at 4 | 6 |
| 2, dedicated first | Dedicated | Still available | 6 |

The final two theorems in Renewal formalize the time window for this specific schedule. This is a counterexample to a universal speed claim, not evidence that waiting improves average performance. Compare renewal delay and source priority together. Useful operational measurements include time to restore each client's authorization and claims that reached an unavailable layer while other eligible funds sat unused elsewhere.

## Reproduce

Run the [ordinary proof runner](README.md#reproduce) and then the independent Python comparison.

    python renewal_checks.py

The second script checks the remaining cash, cumulative payout, pending reservation and two clients' effective authorizations across 59,058 event histories. It compares payment paths in 32,768 three-claim configurations and checks 1,560 timing combinations against a separate clock simulation. These finite checks use Lean and Python. They do not execute the Rust node, Bitcoin transactions or live insurer software.
