# Stalled reviews and the cost of a missing vote

[Specification §10.3 at #89](https://github.com/FaithStandard/BitAid-whitepaper/blob/cf270b9a9c290819803e182f030d2d6718f5dc0d/bitaid_v6_specification.html#L659-L670) preserves a valid draw during a shortage. Time alone cannot complete a review. Money still collectible can change while a random review waits.

## What actually gets a review moving?

[Recovery.lean](Recovery.lean) starts after an original draw is known to be short. Its input is an ordered, complete list of confirmed eligibility checkpoints. It tests availability at each checkpoint plus the draw delay. It proves that the first qualifying checkpoint determines the draw and that appending later checkpoints cannot change the selection if historical eligibility stays fixed.

A reviewer who finishes another case may regain enough room on their bond. That release can provide the next checkpoint without anyone new joining. If a candidate becomes unavailable again before the delayed draw, the earlier release alone is insufficient. Neither mere passage of time nor a permanently undersized pool guarantees a decision. A chain reorganization or late correction to historical eligibility falls outside the append-only proof.

Once seated, supplementary rounds fill only missing positions. With M empty seats and at least one new valid vote per nonempty replacement round until completion, at most M such rounds suffice. This bounds productive rounds only. There is no wall-clock bound and a binding tally may finish sooner. For fixed released claims, a reduction in remaining entry capital cannot improve collection.

## Can one debt crowd out a new seat?

[Attendance.lean](Attendance.lean) models a single entry bond of fixed collectible value, in ordinary fee units F. With no existing obligations a random assignment needs at least 30F and a flagged one needs 90F, solely for no-show capacity. Other eligibility criteria still apply.

| Event on a 100F bond | Used out of 10F capacity | Room left |
|---|---:|---:|
| Flagged seat accepted | 9F | 1F |
| A qualifying replacement triggers the bill | 9F | 1F |
| Another 3F reservation requested | 9F, request skipped | 1F |
| First bill paid and released | 0 | 10F |
| New 3F reservation accepted | 3F | 7F |

Converting a reservation to debt adds no charge. Releasing it twice cannot free extra capacity. The counter stays within the 10% limit across any sequence from the empty book. The replay layer must supply complete, ordered events and authorize releases. The proof does not show that a node received every reservation, or that its recorded balance survives a reduction of the underlying bond.

For a bill, start is the later of the confirmed miss and qualifying vote. The first sufficient payment in anchored order through start + 144 inclusive pays the bill once. The model accounts for the excess and every other deposit as returned, abstracting away relay dust. On a complete record, later postings strictly past the deadline cannot change timely payment status. After the deadline plus confirmation depth has passed, exactly one bill amount is assigned between payment and an unpaid collection claim. Actual recovery requires collectible backing and a valid spend.

## Dependency for fresh flags

The pinned [reservation helper](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb/noshow.rs#L111-L124) excludes entries with the current case ID. [Recording](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb/noshow.rs#L202-L208) also rebuilds the case as a unit. That matters if the [fresh flag proposal](RETRIES.md) allows a prior reviewer to serve again while an old debt is outstanding.

With a 100F bond and a 9F outstanding slot, the isolated helper refuses another 9F in a different case but accepts it under the same case ID. That is a synthetic input. The test does not demonstrate a second actual seat or an overdraw on the current node.

**For the later implementation pass**, exclude only the attempt being reconstructed while preserving outstanding earlier debts, or enforce an eligibility rule making that overlap impossible. Keep one stable bill identity across retries. Test a first attempt that clears after a replacement, a second funded flag before the bill is paid, payment and release, restart, and removal of the payment by chain replay. Confirm that replacing a reviewer within the first attempt neither duplicates nor erases a bill.

## Reproduction

Run the [ordinary Lean checks](README.md#reproduce). For the isolated comparison use the same Rust, Node and Python toolchain as compare.py, with these paths from the pinned prototype a2df002.

    python recovery_checks.py PATH_TO/crates/bitaid-node/src/arb.rs PATH_TO/crates/bitaid-node/src/arb/noshow.rs

The script checks file hashes and extracts the Rust fee, outstanding balance, capacity, checkpoint and [redraw](https://github.com/FaithStandard/Bitaid-prototype/blob/a2df002f63b093ad6cd1ba2a704265cbac4ca439/crates/bitaid-node/src/arb.rs#L2640-L2650) helpers. It supplies a one-seat roster, synthetic history, two-block delay and six-block confirmation depth. It checks 600 fee boundaries, 1,710 draw results and eight same-case and different-case controls. It does not execute full node replay, chain indexing, forced collection or regtest.
