# Review power, committee changes and capital at risk

The three questions use different populations. Reviewers establish a finding. Oracle signers check authority to act on a record. The amount collectible depends on which outputs still back it. A majority of eligible reviewers supplies none of the other two facts by itself.

Sources are the [specification after #87](https://github.com/FaithStandard/BitAid-whitepaper/blob/6ee37882a099cd51c9310fbf26aae02bd6142e72/bitaid_v6_specification.html) §§10.2–10.3, §12, B.1 and B.3 and [prototype a2df002](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/relock.rs). This study adds no protocol requirements.

## How much can one bloc decide?

[Coalition.lean](Coalition.lean) treats one review with full participation, one binary fault disagreement and no separate pay disagreement. E is the eligible population after exclusions, K the supporters of the same reversal and B the scheduled total. Every ordering is considered, including the preliminary three. No probability distribution is needed.

| Eligible E | Scheduled B | Reversal possible at K | Strong fault tally possible at K | Reversal certain at K | Strong tally certain at K |
|---:|---:|---:|---:|---:|---:|
| 28 | 22 | 15 | impossible | 26 | impossible |
| 30 | 24 | 16 | 24 | 28 | 30 |
| 40 | 32 | 22 | 26 | 38 | 38 |
| 197 | 90 | 60 | 72 | 195 | 195 |
| 997 | 90 | 60 | 72 | 995 | 995 |

A possible result needs just one ordering. A certain result must hold in every ordering. Neither tells you how likely it is. For 102 supporters among 197 eligible, the [exact draw study](README.md#review-draw-sensitivity) gives about 0.00976% reversal per started review under uniform sampling and its other assumptions. Repeated attempts can have different eligibility, incentives and correlated outcomes. This figure cannot be extrapolated to a system-wide takeover rate.

- Putting supporters earliest proves the ordinary two-thirds count is attainable through both gates. Strong fault needs at least 24 matching votes and four fifths of B.
- Putting opponents earliest proves three can close an attempt at the preliminary panel. With at most two opponents, every scheduled first round has at least four seats and the final total at least nine. Every gate then passes. A guaranteed strong tally also requires at least 24 seats left after subtracting all opponents.
- Under the ordinary §12 route, a strong tally alone cannot expel an uninvolved arbitrator. Over any list of cases the model requires an attributed wrong vote on the relevant finding. A distinct earlier case follows only if the strike history enforces that rule. The model leaves strike qualification to policy. It excludes probation, no-show sanctions and other routes. It cannot determine whether a majority was truthful or a particular vote morally wrong.

## What must survive committee rotation?

[Handoff.lean](Handoff.lean) follows one logical reservation across arbitrarily many batches and changes of committee. The stable identifier is the obligation and the decision it records. A replacement transaction can have a different identifier. The result requires a final, sealed outgoing record and an incoming record preserving its entries.

For a committee of N with at most F unreliable members, a quorum of Q overlaps a reporting set in at least one reliable member if the set has at least N + F + 1 − Q members. Apply the bound twice, once to export from the previous signing group and once to installation before the next authorization. For five members and one unreliable member, a quorum of four needs three reporting members by this argument. A quorum of three needs four. This is a sufficient overlap rule for the modeled records. It does not set the protocol's signing threshold.

With faithful export, consistent identity, durable installation and enforcement, the two committees can be disjoint. The theorem assumes those behaviors. In the stale-cut example, a complete copy is taken, then the outgoing group records a final decision. The incoming group can have a different decision on that obligation without violating any check against the earlier copy.

**Integration test still needed.** Pause after the copy, complete an outstanding write, restart both sides, then check whether the incoming group observes the final decision before acting. A serialized freeze, or replay through an agreed final boundary with outstanding writes fenced, could supply the hypothesis. The local log and re-lock helper tests do not establish this property. The example is a model boundary, not a confirmed prototype failure. Key generation, signing primitives, chain reorganizations and network liveness are outside these results.

## What happens to a re-locked stake?

[Relock.lean](Relock.lean) separates committee rotation from moving an output. It models one uninterrupted stake without an intervening adjudicated release or withdrawal. The transition checks the old confirmation, completed replay and supplied exclusion flag. Rotation can waive the modeled 144-block delay only. A pending move stops new commitments while preserving existing claims on both representations. The model counts one active value. Confirmation changes the active representation. Induction carries the original root, cold owner, value, minimum hold and obligations through any number of accepted moves.

The verifier must supply the complete obligation set, including earlier hops, entry seizure where applicable and same-block exclusions. The proof assumes validated replacements. It cannot recover an omitted obligation from an incomplete input history.

## How much is still collectible?

[Exposure.lean](Exposure.lean) models distinct obligations in the supplied payment order. At seating, dedicated units covering twice each authorized amount cover at least twice their sum. That assumes no duplicate backing. For final claims, amounts assigned to fully available units are covered separately. An entry balance shared by later claims can pay at most that balance in total.

| Two valid requests of 20 each, entry balance 25 | Collected | Shortfall |
|---|---:|---:|
| One unit still held and one released | 40 | 0 |
| Both released | 25 | 15 |

The example assumes both requests qualify for full recourse and omits transaction costs. A re-lock preserving the balance leaves the modeled total unchanged. Priority can change who gets paid. The model uses already assessed claims and makes no assumption that a released insurer supplement returns. A unit size at acceptance cannot serve as a promise of later recovery.

## Reproduce

Run the [ordinary proof runner](README.md#reproduce). With the Rust and Node tooling described in the README, also run the following against the pinned prototype file.

    python continuity.py PATH_TO_PROTOTYPE/crates/bitaid-node/src/relock.rs

The script enumerates all 126,976 binary orders for E from 12 to 16. These sizes are below the expulsion floor. Larger schedules are covered by the general proofs. It separately extracts four Rust methods over simplified outpoint identities. For chains of zero to 64 moves it checks all 2,145 positions for root, ancestry, descendants and freeze behavior immediately before, at and after the freeze height. It supplies valid histories directly and does not exercise transaction validation, live committee transfer or regtest.
