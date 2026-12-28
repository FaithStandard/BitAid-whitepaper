# Checks against the unsigned-case prototype

These fixtures target [prototype PR #19 at acd2b45](https://github.com/FaithStandard/Bitaid-prototype/tree/acd2b453476606cc050baeb6715a06acd9e766b5). The earlier comparisons retain their historical snapshots. The extracted Rust harness is identical to the pre-merge version at 702d029. The spent-input model includes the merged spender lookup and fallback.

## A keeper can exceed its cap after outputs merge

Take one eligible keeper with a 500,000-sat bond and 100,000 sats available from the deposit after fees. The deposit allocates 5,000 to this keeper. A seizure with 495,020 left can pay it 495,000. The remaining 20 goes to a separate holding script. At this point the keeper has exactly 500,000 across both payments.

With no other outputs, the distribution builder removes the 20-sat output and transfers those sats to the keeper. The result is **500,020 sats**. At a remainder of 330 the holding output survives. The total is conserved in both cases. Checking conservation alone misses the error.

[Boundaries.lean](Boundaries.lean) isolates the pre-merge cap and the effect of every positive residual below 330 in this two-output case. [boundary_checks.py](boundary_checks.py) composes slot_budgets, keepers_shares and the amount-merging part of dist_tx_from. It uses integer destination IDs. The fixture assumes distinct scripts and exercises helper inputs. A live case producing these inputs remains to be demonstrated.

**Implementation question.** Where should a remainder wait if every eligible recipient is at its cap and the holding output cannot relay? Check the final script totals against the deposit and seizure together before signing. Keep a failing plan pending until a permitted allocation is available.

## A one-sat minimum changes the fee estimate

The full-pressure model holds active demand at twice capacity and samples every 18 blocks. Each 56 steps the positive rate halves using integer shifts. Tick 57 uses 12,500 ppm. After 840 steps the next rate is zero. A nonzero rate always adds at least one sat. The following are Python results.

| Starting sats | After 1,008 blocks | After 15 weeks |
|---:|---:|---:|
| 1 | 57 | 841 |
| 40 | 112 | 904 |
| 330 | 1,255 | 5,119 |
| 1,000 | 3,924 | 15,718 |
| 100,000 | 398,544 | 1,605,799 |

The roughly 16× estimate in §10.6 works much better at ordinary denominations. At 40 sats the first increase is exactly 2.5%, yet the final ratio is 22.6×. Specify the minimum increment and its scope. The Rust counter resets at equality as well as below target. The test also checks grace starting at block 18 and ejection at 54. These are isolated market inputs. Whether a live panel can start that low depends on upstream constraints.

## Unsigned cases

[Unsigned.lean](Unsigned.lean) separates timely filing from certificate admission. It models the caller-only wait through the hold block, replay gaps, untimed messages, chain timestamps, three distinct committee receipts and the spent-input filter. It assumes valid membership, signatures, complete blob coverage and the results of chain lookups. The model does not reconstruct a verdict from messages, authenticate receipts or execute RPCs.

## Reproduce

Run from this directory. The optional Git checkout must contain the pinned commit. The runner reads committed files without changing the checkout.

    python boundary_checks.py
    python boundary_checks.py /path/to/Bitaid-prototype
    python check.py
    python check.py --exploratory

The second command requires rustc and compares the market, weighted payments, keeper outputs and two queue transitions. The last two require Lean 4.29.1. A match includes the cap discrepancy by design. Once corrected, replace the diagnostic with a final-cap assertion.
