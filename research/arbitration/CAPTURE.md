# Package 01 apprehension payments

[Capture.lean](Capture.lean) isolates §11.4.1 before satoshi rounding. Each rate applies to one proven aggressor's portion of the apprehension budget. The model assumes a valid offer and findings. It does not decide whether an attempt was honest, a person was the aggressor or a recording was valid.

## What changes an award?

For an eligible failed attempt at a good-faith percentage g, the total with identification is 1,000 + 40g basis points. Without identification it is 50g. The difference is 10(100 − g) basis points. At 100% both total 50%, yet the recipients can differ. The identifier still receives 10% and the person who attempted the restraint receives 40%. With no identification, that person receives 50%.

For transfer with positive wait w and paid coverage p, the total is (67w + 33p)/(100w). The unpaid part is 33(w − p)/(100w). Full payment requires full paid coverage. Even zero paid coverage leaves 67% to eligible apprehenders, more than the maximum failed attempt. These bounds assume positive contribution weights for the earned portions. A transfer at once is tested separately.

## Comparison with Rust

[The runner](capture_checks.py) extracts the exact fraction, pool, monitoring and package helpers from [packages.rs at acd2b45](https://github.com/FaithStandard/Bitaid-prototype/blob/acd2b453476606cc050baeb6715a06acd9e766b5/crates/bitaid-core/src/packages.rs). It checks the source digest, removes serialization attributes and supplies the package fields read by the helpers. A 200,000,000-sat reward keeps all results integral. Seat 2 earns protection in full. Seat 0 earns restraint or attempt pay. Seat 1 earns identification. Monitoring depends on the interval.

| Grid ID | Finding or recording pattern |
|---|---|
| 0–2 | No aggressor, uncertain, proven with no attempt |
| 3–4 | Eligible attempt without and with identification |
| 5–7 | Identification with an unsigned case, death or release excluding attempt pay |
| 8 | Restraint and notice |
| 9–11 | Transfer with one paid view, declared system overlap, or one quarter paid |
| 12–13 | Restraining recorder priority or two equally early views |
| 14 | Two aggressors, one restrained and one identified |
| 15–18 | Earlier non-restrainer, undeclared system overlap, instant transfer, or two restrainers at six hours |

Each row runs at 0, 1, 2,500, 4,999 and 5,000 basis points and every integer good-faith percentage from 0 through 100. The runner compares the three reward amounts and unused balance against Lean. Rust assertions check the earned totals and the unchanged 6,000/4,000 bounty split. The inputs are helper fixtures. They bypass ballot validation, clip derivation, source allocation and transaction assembly. The fixed grid is separate from the general rate proofs.

Run from this directory with Lean 4.29.1, Python and rustc using the merged #19 checkout.

    python capture_checks.py /path/to/Bitaid-prototype
