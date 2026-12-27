# How much shared insurance survives the next claim?

[§4](https://github.com/FaithStandard/BitAid-whitepaper/blob/73fed385924aefc86a97b7e17f6c8401c7122062/bitaid_v6_specification.html#L399-L402) asks for conditional and independently collectible amounts. [§11.7.1](https://github.com/FaithStandard/BitAid-whitepaper/blob/73fed385924aefc86a97b7e17f6c8401c7122062/bitaid_v6_specification.html#L1262) limits each draw by the source and its authorization. A useful third figure for a particular claim is **how much eligible capacity can disappear before that claim is underfunded**.

## A small payment can consume a large commitment

Two responders have separate incidents. Their primary source is a single 10-unit outpoint. One is authorized for 2 and has a dedicated backup of 2. The other is authorized for 8 and has no backup. The claims are 2 and 8. The insurer has 12 units of gross backing.

| Anchored order | First payment | Second payment | Total insured | Uninsured by these layers |
|---|---:|---:|---:|---:|
| Small then large | 2 | 0 | 2 | 8 |
| Large then small | 8 | 2 | 10 | 0 |

In the first order the insurer receives 8 units of change before fees. The larger claim has no authorization against that new outpoint. In the reverse order, the small claim can use its dedicated backup. Both results follow the existing order rule. No one gets to reorder a claim for a better result. These examples stop before the personal bond and exclude fees. A shortfall here need not be the victim's final loss.

Dividing the 10 into dedicated outputs of 2 and 8 before acceptance covers both orders at the same gross capital, with the original 2-unit backup untouched. This comparison omits the extra output costs and any benefit from using one source for many contingent promises.

## When sharing helps

Consider three clients and 12 units of capital. Give each a dedicated primary of 2 and access to a common 6-unit backup with a limit of 4 per client. Compare three independent 4-unit policies. Every active claim is for 6. Each client has a one-third chance of a claim over the period in both scenarios.

| Joint loss pattern | Expected pooled payout | Expected dedicated payout | Expected claims |
|---|---:|---:|---:|
| Exactly one client claims, uniformly selected | 6 | 4 | 6 |
| All three claim with probability one third, otherwise none | 10/3 | 4 | 6 |

In the second scenario, the three claims are distinct incidents before replenishment. When all three claim, the first gets 6 and the other two get 2 each. Independent cover gives each 4. In a mixture of these two specific distributions the mean payout is equal at 75% weight on the second distribution. That weight is neither a correlation coefficient nor a universal cutoff. The joint distribution changes while each customer's individual risk stays constant. Expected payouts alone cannot determine premiums, profitability or fairness.

**Operational implication.** Keep dedicated and contingent amounts visible separately. For insurer planning, stress the same book with simultaneous incidents, time to reauthorize change and losses clustered by region. Compare uncovered amounts by client as well as portfolio totals. No change to eligibility or claims priority is proposed.

## What Lean proves

[Portfolio.lean](Portfolio.lean) composes the existing responder liability planner across an arbitrary ordered list. Each selected input retires on confirmation. Across the sequence, an outpoint is consumed at most once. An earlier incident cannot reduce a payment backed entirely by separate inputs.

[Resilience.lean](Resilience.lean) measures C, the total initially available to this client after per-source limits, D, this client's capacity removed by earlier claims, and N, the requested amount. The client's stack has distinct outpoints.

- Remaining funded amount equals min(N, C − D).
- Full funding survives exactly when N + D ≤ C. When C ≥ N, the initial spare capacity is C − N.
- The reduction in payment equals max(0, D − max(0, C − N)). D counts the client's lost authorization on the retired source, not the amount another client received.
- Counting only proven independent inputs gives a lower bound. It can be conservative if competing claims cannot exhaust all shared layers together.

The equations hold for confirmed settlements on one canonical history without new authorization. The model accepts authenticated layer ordering, original spendable values and client limits as inputs. Combine obligations within a single incident first. A blocked signature is pending and must not be booked as a settled shortfall. A reorganization requires replay. Newly authorized change begins a new snapshot. The examples concern liability draws only, excluding misconduct, fees, dust, asset recovery and settlement timing. No estimate of real claim frequency is made.

## Reproduce

Run the [ordinary proof runner](README.md#reproduce) and then the independent checks.

    python portfolio_checks.py

The second script checks both payments and consumed outpoint IDs against an independent Python implementation for 4,116 histories. It uses two portfolio designs, all six orders and all triples of claims from 0 to 6. It then uses exact fractions for 101 mixtures with the same marginal probabilities. The Lean proofs check the two endpoint payout examples and the algebraic crossover. The script does not invoke a Bitcoin node or Rust settlement code.
