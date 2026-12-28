# Bitaid trust boundaries in Lean

Start with [the trust inventory and two open questions for draft #84](TRUST.md). The proofs cover selected protocol models. The comparison with Rust covers isolated functions on fixed inputs.

See [review power, committee changes and capital at risk](CONTINUITY.md) for all-order voting bounds, record transfer, multi-hop re-locks and collection after units release.

See [fresh review attempts](RETRIES.md) for retry limits, funding, and the difference between preliminary clearance and a pending review.

See [stalled reviews and missing votes](RECOVERY.md) for conditional progress, the 10% reservation ceiling and a cross-attempt accounting check.

See [concurrent seat capacity and outside borrowing](CAPACITY.md) for output matching, repayment deadlines and the distinction between protocol collateral and personal loss.

See [declared credit and repayment evidence](CREDIT.md) for the optional financing model, aggregate balances, payment reuse and limits on what a lender can verify.

See [insurance across separate incidents](PORTFOLIO.md) for shared outpoint retirement, coverage remaining after competing claims and equal-capital comparisons.

See [renewal and insurer layer priority](RENEWAL.md) for change authorization, competing uses of a backup and the limits of faster replenishment.

## Exact responder payouts

[Where each satoshi goes](PAYOUTS.md) covers largest-remainder rounding, tie-breaking, destination eligibility, consolidation of small outputs, and 3,440 comparisons with the prototype. The pot is conserved even when a larger pot gives one seat a smaller share.

[SP1 sources and refunds](SOURCES.md) checks caller-first funding, seat and script totals, and the limits of package isolation. The pinned helpers can change a seat total by one satoshi even when all positive outputs clear the dust threshold.

## What can a single signer verify?

For one funding outpoint, a signer records a terminal spend decision and may separately certify a finding that the caller side did not complete the required signing procedure. The finding alone cannot spend funds. The log can still authorize a matching unsigned-case payout after certification. Eligibility, matching the payout to the evidence and deciding whether to certify are upstream responsibilities.

[Settlement.lean](Settlement.lean) models the local recording policy in [stall_live.rs](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/stall_live.rs#L909-L940) on the prototype integration branch. It assumes exact identifiers, serialized requests, a consistent starting state and durable storage with no rollback. A request can be refused, accepted or repeated. Over any finite sequence, the recorded spend and certificate persist. Once a certificate is recorded no incident may follow. An incident also excludes a subsequent certificate. Stall plans with identical transaction IDs but different plan identifiers are distinct. Nine executable examples check the abstract transition function.

[Trust.lean](Trust.lean) applies [Factoring Trust's characterization_cohesive](https://github.com/Cyphrme/factoring-trust/blob/6d4a9286c5654efc96dae335b502561681cbed73/Core/Foundation/Characterization.lean#L701-L710) to this record. Growth means any finite sequence of these operations. The commitment is the full two-field state. The library's oracle stratum allows all predicates, so it places no computational restriction on a verifier. It has no connection to Bitaid's oracle pool.

| Claim | Result in this model |
|---|---|
| This signer recorded this precise spend decision | Enduring verification follows from persistence. |
| This signer has no spend on record | True initially, falsified by an accepted signature request. |
| No other signer has privately signed | Undetermined when the same local record is compatible with either value of the hidden context bit. |

The third result assumes both contexts are possible. It does not show that they occur in a live deployment. None of these proofs verifies the Rust implementation, a Bitcoin commitment, concurrent processes, crash recovery, global quorum agreement, chain completeness or the truth of a physical event. The next correspondence check should compare acceptance and refusal traces with the pinned Rust revision, including interrupted requests and restarts. A local invariant alone cannot justify releasing funds.

## From one signer to two signing routes

[Quorums.lean](Quorums.lean) asks when two authorizations must agree. Each position represents one distinct signer in a fixed roster for a single outpoint and key generation. For an honest member who signed both, the records must lie on one durable, serialized history in either order. The proof uses Settlement.oneSpend and counts overlaps across the two decisions. For pool quorums of sizes q and r in N seats, at least q+r−N signers are shared. If this exceeds the number of faulty pool members, one shared honest history suffices.

| Two proposed spends, pool of five | Minimum shared pool members | Sufficient for agreement via overlap |
|---|---:|---|
| Both preferred (4 and 4) | 3 | At most two faulty pool members |
| Preferred and fallback (4 and 3) | 2 | At most one faulty pool member |
| Both fallback (3 and 3) | 1 | No faulty pool members, or no faulty committee members |

Two fallback spends also require exactly three of the same five archivists each. Their committee overlap is at least one. These are sufficient conditions for agreement, not thresholds at which a theft occurs. They do not prove availability, correct replay, key generation, independence of operators or application of the log rule by the software. The committee result concerns the stall funding output only. Other holdings may use different committee sizes. These signers are separate from the arbitration voting population.

## Deposit allocation and Rust comparison

[Deposit.lean](Deposit.lean) proves seven results for natural-number accounting before output merging. Eligible fees are supplied in order. The remainder funds up to 20 slots at a 330-sat floor. Low indices receive the spare sats. A zero cap models a missing slot. For a fixed remainder, changing one cap cannot change another slot's award. Fees, awards and the refund sum to the original deposit. These results assume correct inputs and do not establish eligibility, proof of storage, recipient identity, machine integer bounds or final transaction validity.

**A boundary after allocation.** In an isolated fixture with 10,000,020 sats, no fees, 20 distinct filled slots capped at 500,000 and no other wallet output, deposit_outs assigns each slot 500,000 and the wallet 20. The pinned merge_outputs folds the small wallet output into the first largest output. The wallet receives zero and the first host receives 500,020. The sum is conserved but the cap is lost. A second fixture uses a 3,999 cap. This tests the helpers, not a reachable network case. Other payouts to the wallet can absorb the small refund before the dust rule applies. A settlement policy should specify where an unrelayable remainder goes and validate caps after all output adjustments. The diagnostic asserts the pinned behavior so any change calls for review.

**How a small remainder can arise.** This is a low-priority rounding test. The default 100,000 deposit less a reimbursed 60,000 panel leaves 40,000, or 2,000 per slot when all 20 qualify. For a custom deposit of 60,020 the same fee leaves 20, which funds no slot. In isolation the merge credits the 20 to the larger payment. If the wallet already receives 600,000 on that same script it instead receives 600,020. Both paths are regression checks. They do not establish end-to-end reachability or change payout policy.

## Insurance commitments

[Collateral.lean](Collateral.lean) treats an authorized insurance source separately from the caller deposit. In the unsigned-case branch no insurer payouts are assumed. The reference for the insurance model is the prototype's separate [layer-0 draw function](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-core/src/layer0.rs#L320-L345), ordered source allocation and durable source authorization log.

- For one source, draw the largest allowed amount within the request and authorization. Each winner must be able to receive at least 330 sats and a partial draw must leave at least 330 for return. A skipped source remains unspent. When the authorization is 100,000, a request for 99,800 with two winners draws 99,670 and returns 330.
- For a verified ordered list, the plan stays within the overall cap and uses a subsequence of source identities. Duplicate source identities are rejected at the planner boundary. Greedy order can leave a small unpaid remainder even when a different order could pay in full. An 800 source followed by a 1,000 source pays only 800 on a 1,000 request for one winner. The remaining 200 is too small to draw. Reversing the order fills the request. This is a consequence of priority.
- Across two successful batches sharing a single serialized ledger, an outpoint in both must have the same authorization. This permits replay of an identical decision. It does not show two independent nodes share state. The proof assumes canonical outpoints, exact authorization identities, verified amounts and atomic persistence without rollback. It does not establish solvency of concurrent contingent cover or verify storage and network behavior.

## Comparing the helpers

[compare.py](compare.py) extracts unmodified function bodies for preferred_threshold, ordinary_threshold, compute_source_draw, deposit_outs, merge_outputs and review scheduling from [Bitaid-prototype at a2df002](https://github.com/FaithStandard/Bitaid-prototype/tree/a2df002f63b093ad6cd1ba2a704265cbac4ca439). It uses distinct integer script identifiers and compiles the helpers to WebAssembly. Both fee requests use a single destination. [Vectors.lean](Vectors.lean) emits 1,001 review schedules (eligible counts 0–1,000), 720 insurance draw cases, 256 pool sizes and 2,250 combinations of deposit, fees, filled prefix and uniform cap. All schedules, draw amounts, unused returns, threshold pairs and pre-merge amounts matched. Skipped draws correspond to no transaction, represented by two zeros. This is finite differential testing. No full Rust node, Bitcoin scripts or regtest were involved.

To reproduce the optional comparison, copy the exact LF files from the pinned prototype into a single directory: crates/bitaid-core/src/layer0.rs, crates/bitaid-core/src/stall.rs, crates/bitaid-core/src/payouts.rs, crates/bitaid-node/src/stall_live.rs and crates/bitaid-node/src/arb.rs. The runner verifies their hashes. Use Rust with the wasm32-unknown-unknown target, Node.js, Lean and Python. Tested with Rust 1.88.0 and Node 24.24.0.

    python compare.py PATH_TO_FIVE_FILES

## Missing vote that can change pay

[Missing.lean](Missing.lean) and [missing.py](missing.py) reproduce a disagreement with §10.3 at the pinned prototype revision. See [the fixture and decision rule](TRUST.md#one-missing-vote-can-change-pay). Run with the same source directory and Rust tooling as compare.py.

    python missing.py PATH_TO_FIVE_FILES

The expected output for the old Rust helper is [1, 1, 0]. This is a regression witness. A corrected implementation should return [0, 1, 0] on this fixture. The script also checks the candidate rule against all completions of 3,125 small count configurations. [Joint.lean](Joint.lean) covers the combined advancement gate and final fault, pay and strong-fault tallies once candidates are fixed. The same script compares 66,104 decisions with exhaustive completions under varying ballot restrictions.

## Arbitration study

27 December 2026 · Research note for FaithStandard, Claude and Neon
Source: FaithStandard/BitAid-whitepaper, main, bitaid_v6_specification.html, Git blob a2a9e8156485a4e90dd9d9c48b3c716996cccbb7. Line references below apply to this snapshot. No normative edits.

## What survives without assumptions about ideology?

A registry majority, a blocking group and enough votes to expel a particular arbitrator are three different things. A vote against correction by more than one third of the scheduled panel can prevent a two-thirds overturn. A 46–44 majority in a full review falls short of both 60 for reversal and 72 for the expulsion tally. At exactly 45–45 it also takes just one more vote to form a majority, but 15 more to reverse.

The §12 remedy at line 1401 follows individual votes on the particular case. Expulsion also requires a qualifying prior event. A first directional reversal can cost the case unit, and a released unit may leave recourse against the entry bond. So neither the 80% bar nor the 24-vote floor protects every satoshi until expulsion. The model captures necessary conditions for this one expulsion path. It makes no system-wide custody or implementation claim.

### Admission, growth and turnover

Let n be initial membership and k supporters of one position. Let g be net new seats, t replacements, w admissions won by that group and d supporters who depart. With fixed individual positions and all vacancies refilled, the final share is (k+w−d)/(n+g). The exact strict-majority test is 2(k+w) > n+g+2d. With no turnover, a group starting at or below half and winning at most half the openings cannot become a strict majority. This holds over any number of years aggregated. With turnover, 49 of 100 can become 51 of 100 if two nonmembers of that group leave and its candidates win both replacements. Nobody needs to change beliefs.

Line 635 opens max(1, floor(0.0006 × active seats)) per 1,008 qualifying blocks plus one such batch every 52,560 blocks. Under continuous qualifying demand, immediate fills, no exits and a starting pool of 50, there are 52 demand windows plus one annual opening. That is 103 seats, a 106% increase. An initially absent group needs 52 of those 53 openings for a strict majority. This is a capacity illustration. It assumes every window qualifies and counts seats before probation, labor and case-specific filters. No applicant success rate is assumed. The quoted roughly 3% annual growth rate describes large pools. The one-seat minimum dominates small ones. Line 695 still quotes 432 blocks.

Exam performance is evidence about behavior. If two people give identical observed answers and have different intentions, a deterministic classifier of those observations alone cannot always classify intentions correctly. This conditional theorem is silent about whether such a pair exists or how often imitation succeeds. The model assumes neither ideological conversion nor widespread deception. A useful empirical test would freeze the canon, blind-score unseen cases by predicate, separate ambiguous evidence from disagreement about rules, and measure out-of-sample agreement over time. Do not infer hidden allegiance from that score. No 30-year forecast is needed for these results.

## Review draw sensitivity

E counts independent eligible reviewers after exclusions. K support the same alternative to the existing ruling. Under lines 663–668, at E ≥ 12 the schedule has B = min(90, floor(4E/5)) seats. Expulsion needs max(24, ceil(4B/5)) matching fault votes. Even unanimous support can meet this tally if and only if E ≥ 30. At E = 30 all 24 scheduled votes must match. Below 12, expansion waits, so the script declines to model a final tally.

Correction for the scaled schedule at E = 28. Rust fills the earliest round with spare capacity before moving on. The 22 seats form rounds of 10, 6 and 6, with the preliminary three included in the first ten. The previous Python study used 9, 7 and 6, understating the overturn probability for K = 16 at 3.34%. The corrected result is 3.49%. The 197- and 997-eligible rows are unchanged. The differential test also compares Python from E = 12 onward. A schedule shape below the minimum does not authorize a draw.

The Python check counts exact permutations by grouping supporters into the preliminary three, remaining first round, second round, third round and undrawn seats. It includes early stopping. Each placement of the K supporters among E positions has equal weight. Assume all votes valid, a single binary disagreement, no other pay dispute sustaining the review, uniform sampling without replacement and no replacements or eligibility changes. Figures condition on the review starting. They omit the prior strike and other remedies. The probabilities concern a matching tally, not a financial loss or an estimate of real-world capture.

| E | K | Scheduled | Overturn | Expulsion tally |
|---:|---:|---:|---:|---:|
| 28 | 16 | 22 | 3.485555% | 0% |
| 28 | 16 | 28, alternative launch rule | 0% | 0% |
| 28 | 28 | 22 | 100% | 0% |
| 28 | 28 | 28, alternative launch rule | 100% | 100% |
| 197 | 102 | 90 | 0.00976049% | 1.31271 × 10⁻¹¹% |
| 997 | 510 | 90 | 0.130004% | 3.15901 × 10⁻⁷% |

The last two rows each start with 51% of the registry supporting a reversal and exclude three original judges from the other side. The larger registry's sample is a smaller fraction of the population, so its tail can be larger. If the 51% instead defends the ruling, the other 95 of 197 have only a 0.000161867% chance of reversing it under these assumptions. The same mechanism that protects a sound ruling can preserve a mistaken one. This model cannot tell which is correct.

## Findings against the original snapshot

[PR #86](https://github.com/FaithStandard/BitAid-whitepaper/pull/86) addresses the first two findings. The comparisons above preserve both readings for reproducibility.

1. Retire the whole-pool sentence at line 642 in favor of a single §10.3 schedule, including at launch. Explicitly acknowledge that with fewer than 30 eligible reviewers this path cannot expel anyone. If the whole-pool exception is intentional, specify the denominator, group sizes for 91–99 eligible members, recusals and transition instead. The table's whole-pool comparison assumes the same gates and ratios with B = E = 28.
2. Replace the stale growth summary at line 695 with a reference to line 635. Label the 3% figure as large-pool, excluding turnover. Track new seats, replacements and newly qualified voters separately.
3. Distinguish demonstrated calibration from latent intent at line 639. Keep the canon and live performance as separate measurements.

## Reproduce

Run from this directory with Lean 4.29.1 and Python 3.9 or later.

    python check.py

The runner retrieves only two upstream Lean files pinned by revision and SHA-256, compiles them in a temporary directory, checks all 38 local modules with warnings treated as errors and runs the Python enumeration. Use --source PATH for an offline copy of the pinned upstream tree with LF endings and --lean PATH for a specific executable. No Mathlib is needed. The Rust comparison runs separately.

The local modules contain 300 named theorems and 43 examples. The runner asks Lean for the transitive axiom dependencies of each named theorem and rejects dependencies outside propext, Classical.choice and Quot.sound. Explicit theorem hypotheses still matter. The numerical probabilities are independently computed in Python. Its checks exhaust E=12 across all K against a separate enumeration, compare feasible count bounds through E=50, and check unanimous and zero support through E=250.

Reference: [Factoring Trust](https://github.com/Cyphrme/factoring-trust).
