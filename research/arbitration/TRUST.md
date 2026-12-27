# What the BitAid proofs establish

An insurer can ask how much a particular authorization can spend, whether another signer can authorize a conflicting plan, and whether a second customer can still count the same collateral. Those are three separate questions. The first is arithmetic. The second needs shared signing history or sufficient honest overlap. The third depends on which outputs remain live when the customer needs them.

The [README](README.md) gives reproduction steps, numerical examples and the original review study. This extension compares [the specification after #86](https://github.com/FaithStandard/BitAid-whitepaper/blob/e7475565fe8561b2a9755483060efcc0c0b102ba/bitaid_v6_specification.html), [draft #84](https://github.com/FaithStandard/BitAid-whitepaper/blob/e92406b5a052f2d517e174d543b965e4d1790bcc/bitaid_v6_specification.html) and [prototype a2df002](https://github.com/FaithStandard/Bitaid-prototype/tree/a2df002f63b093ad6cd1ba2a704265cbac4ca439). The unsigned-case and archive rules below refer to the draft. These findings do not amend it.

## One missing vote can change pay

**Prototype follow-up for §10.3.** In [round_decided at a2df002](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb.rs#L54-L93), completions are compared by review state, overturned keys, strong fault and preliminary clearance. A pending next round carries no overturned key. Two completions can advance with different first-round candidates and still look identical to this comparison.

Take the full schedule. All 29 available first-round votes agree on changing fault, including the preliminary three. On pay, 14 favor A, 14 favor B and one upholds. One seat is missing. In both completions below, all 60 later reviewers favor A on pay and agree on changing fault.

| Last first-round vote | Pay candidate fixed at round one | Its final support | Pay ruling |
|---|---|---:|---|
| A | A by 15–14 | 75/90 | Reverse to A |
| B | B by 15–14 | 15/90 | Keep original |

[missing.py](missing.py) extracts the pinned Rust decision, candidate selection and evaluation functions. It supplies simplified ballots and key projections. The helper treats the round as decided. Both resulting pay rulings reproduce under the same later votes. Neither completed first round needs a tie-break. [Missing.lean](Missing.lean) checks both gates, counts and thresholds. This shows a decision-function discrepancy under those inputs. The test does not establish a live payout or validate full wire ballots.

**Suggested correction.** Whenever round one advances, establish that each advancing key is fixed, including one whose own tally did not open the gate. If either can change, supplement. For each question, ignore the original when choosing a challenger. The current leader must still beat every rival given all missing votes, applying the same canonical tie order. Include possible unseen keys. If there is no challenger yet, an admissible dissent can introduce one. Do not require a fixed challenger if every completion closes the review without advancing any.

The positive-leader proof covers arbitrary ordered IDs and any number of missing seats. The condition is sufficient under coordinate bounds and necessary if all missing seats can select each rival. For an already fixed candidate, checking the two endpoints suffices for a single monotone tally threshold. [Joint.lean](Joint.lean) extends this to the joint gate and the final reversal and strong-fault tallies.

Once the candidates are fixed, compare the baseline where all missing seats uphold against two hypothetical tallies. Give fault its maximum extra support in one tally and pay its maximum in the other. The gate is an OR and each final threshold depends on only one count. The tests are exact when the baseline and each maximum are attainable, even if the two maxima cannot occur together. With upper bounds alone, agreement still establishes stability. Disagreement then needs a feasibility check to avoid unnecessary replacements.

The script checks every combination of per-seat permissions on up to three missing seats with upholding always allowed, at selected margins for 9, 30 and 90 scheduled votes. It compares all feasible completions with the endpoint rule. Mapping real ballot validation to attainable maxima, accounting for prior missing seats and checking durable replay remain implementation work.

## Two decisions for draft #84

### Can a caller enter the unsigned-case queue?

§3.6 lets the caller claim. In [§10.7](https://github.com/FaithStandard/BitAid-whitepaper/blob/e92406b5a052f2d517e174d543b965e4d1790bcc/bitaid_v6_specification.html#L747-L748) the certificate identifies the caller as eligible, then the queue accepts only a listed seat's posting key. A timely caller-only claim could therefore exist without ever qualifying for a queue position. This is a textual conflict found while modeling the rules.

Suggested change if caller claims are intended. Accept the caller key named by the certificate or a listed seat key. Keep all existing deadline, fee, certificate and escrow checks and the separate caller-only timeout. Test caller only, seat only, both, an unrelated key and a late claim. An implementation must distinguish timely filing from later attachment of the certificate.

### How many shards did the deposit actually buy?

In [§3.6](https://github.com/FaithStandard/BitAid-whitepaper/blob/e92406b5a052f2d517e174d543b965e4d1790bcc/bitaid_v6_specification.html#L362-L367) consider 20 distinct slots with valid log proofs. Slots 1–10 prove only upload A. Slots 11–20 prove only B. No backup proves both. Each upload reaches half, so both are required. Each also reaches the ten-shard reconstruction threshold. Zero first-round slots qualify for payment because each winner must prove both. See [distinctQuorums](Archives.lean).

A redraw might repair this. It can also receive no answers. The example says nothing about whether the original uploaders still have copies. Even with perfect overlap, paying ten distinct slots at a 330-sat floor requires at least 3,300 sats after fees. That is a necessary lower bound. Caps, missed slots and short terms can still leave fewer than ten.

Suggested minimal change. Keep the existing proof rule. Report separately for each upload how many distinct shards were proven and how many have a funded winner covering the requested term after the last draw. Mark fewer than ten funded shards as insufficient for independent reconstruction from these contracts. Count only one copy per index. Re-evaluate at contract expiry and failed checks. Leave unearned funds on the existing refund path. A repair round would be a separate policy choice.

## Where the proofs end

| Question | Lean result | Required outside the model |
|---|---|---|
| Can an earlier decision change? | [Settlement](Settlement.lean) and [Trust](Trust.lean) show persistence for accepted terminal records and the limits of local knowledge. | Exact plan identities, serialized durable writes before release, no rollback and correct eligibility checks. |
| Can two sets of signers disagree? | [Quorums](Quorums.lean) bounds overlap. [Distributed](Distributed.lean) connects an honest shared member's ordered source reservations to agreement, including mixed routes. Separate ledgers can disagree. | Actual common identities, bounded faults, stable authority or safe migration across rotations. Availability requires enough responsive signers. |
| When is absence meaningful? | [Unsigned](Unsigned.lean) treats one signing round, replay gaps, bundle timing and claims. [Records](Records.lean) proves that a closed claim window stays closed under strictly later extensions of a complete prefix. | Valid signatures, complete replay, correct roster, deadlines and burial. Missing old records or chain reorganizations require fresh evaluation. A certificate cannot establish who privately tried to sign. |
| Can review votes conflict? | [Schedule](Schedule.lean), [StagedReview](StagedReview.lean) and [Composition](Composition.lean) connect sized rounds, preliminary expansion, separate pay and fault gates, uniqueness of a two-thirds reversal per question and the minimum registry for expulsion. A binding result survives filling more missing votes consistently. | Canonical ballot projection, ties, actual eligibility and unique seats. The all-completions definition supplies a standard for checking a no-show algorithm. It does not certify the Rust algorithm. |
| Does 51% control everything? | [Review](Review.lean) bounds counts, growth and turnover. [Exact enumeration](review_counts.py) measures one conditional binary review. An eligible majority alone gives no deterministic guarantee of reversing every verdict. | Selection fairness, funding, participation, evidence, correlated behavior, repeated draws, strategic entry and actual intent. A judgment about facts and authority to spend are distinct. |
| Is the deposit accounted for? | [Deposit](Deposit.lean) conserves fees, awards and refunds before merging. [Archives](Archives.lean) separates proof, selection, funded capacity and ongoing availability. | Valid evidence, identity and price inputs, actual contract terms, repair, transaction construction and relay. |
| What can a layer cover? | [Collateral](Collateral.lean) and [Coverage](Coverage.lean) bound source draws and model overlap, retirement, priority and shortfalls. A retired source cannot supply new coverage in the model. | Correct outstanding commitments and spend status, independent replacement authorization, actual control, claims correlation, costs and pricing. No profitability or solvency conclusion follows. |

## Application of Factoring Trust

[Upstream theorem](https://github.com/Cyphrme/factoring-trust/blob/6d4a9286c5654efc96dae335b502561681cbed73/Core/Foundation/Characterization.lean#L701) is invoked directly in Trust, Records and Archives. Each application specifies what the observer sees and which future changes are allowed. The identity commitment exposes the modeled record. The unrestricted predicate stratum imposes no practical computation budget. These applications test information and persistence. They do not prove an efficient verifier over a short commitment.

A signer can establish its recorded decision. It cannot infer every other signer's private behavior. A complete closed prefix can establish no timely claim under append-only growth. Early silence can change. A historical shard proof can remain on record after a server stops responding. Different claims require different observations, even for the same case.

## Next implementation checks

1. Replay identical signed histories through the node and the model, including restart, missing blocks, late attachments and replacement of a chain prefix. Compare pending as well as terminal outcomes.
2. Exercise source reservations across signer rotation and recovery. Verify durable state transfer before relying on overlap across epochs.
3. Compare the production missing-vote shortcut to exhaustive completions on small panels with competing pay and fault answers. Pin the tie policy first.
4. Replay the two-upload fixture through assignment, redraw, caps and expiry. Compare each upload's funded distinct indices at the same horizon.
5. Check full transactions and recovery paths on regtest. The [helper comparison](compare.py) tests extracted functions using simplified data. It does not execute the node or certify transaction validity.
