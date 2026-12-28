> Exploratory only. This proposal is outside the specification.

# What can a prospective lender verify?

This independent research model studies [the optional financing proposal in #92](https://github.com/FaithStandard/BitAid-whitepaper/pull/92). It does not activate a credit market or add a consensus rule. The [earlier study](CAPACITY.md) explains why an escrow alone cannot reveal an operator's personal risk.

## A dashboard needs a height and an evidence scope

Suppose a lender can retrieve one declaration for 5 units. There is also one unavailable event. If the event was a principal payment of 3, the correct balance is 2. If it was another advance of 3, the correct balance is 8. The same visible 5 can be too high or too low. The counterexample in [Disclosure.lean](Disclosure.lean) works even with honest, valid records.

Display the last complete balance and its block height. Treat the current amount as incomplete until replay can include the gap. A complete **declared** balance still excludes private arrangements and other identities. Even with perfect archives it is not the operator's total debt.

## Verified properties

| Question | Result under this model |
|---|---|
| Can two declared loans allocate more than one output holds? | Accepted original allocations stay within the verified output value. Repayment never replenishes that original allocation. |
| Can a loan be activated again after repayment? | The loan ID remains recorded. A new advance requires a new ID and eligible backing. |
| Can a payment be credited twice? | A successfully used receipt stays marked across any append-only extension. Reusing its ID cannot reduce any loan, even a different loan. |
| What if the payment only covers interest or fees? | It reduces charges while the principal counter stays fixed. Zero principal alone cannot establish that all charges were settled. |
| What if the collateral moves or is seized? | A collateral event alone leaves principal unchanged. Updating the separate live-backing index is outside the model. |
| Can the running total drift from the individual loans? | For every finite history starting empty, cumulative advances equal credited principal plus outstanding principal. Outstanding principal equals the sum over all recorded loan IDs. |
| Can the same credit limit be exceeded by simultaneous offers? | Yes. Two independent 4-unit advances each fit a lender's 5-unit limit on an empty snapshot. On distinct outputs both can activate and total 8. Publishing a snapshot does not reserve a lending limit. |

[Credit.lean](Credit.lean) defines the transitions. [Balances.lean](Balances.lean) proves conservation and equality with the individual accounts by induction. It sums all IDs below any sufficiently large cutoff, rather than assuming a maximum loan count. [Disclosure.lean](Disclosure.lean) checks persistence over a complete, append-only record. A historical credit persists. Zero outstanding today can change tomorrow, and a public zero cannot certify absence of private debt.

## Assumptions and next integration checks

Each event arrives in canonical order on one network. The model assumes upstream validation of signatures, role keys, unique identities of outputs and payment receipts, agreed payment destinations, disbursement and allocation between principal and charges. A real implementation must prevent different IDs for the same payment. A rejected event does not consume an ID. The model ignores invalid updates for balance calculations. An application should surface conflicts for review.

The ledger uses a fixed original principal and fixed charges per loan. It rejects overpayments in either field. Treatment of excess, partial private settlements and amendments remains a design decision. No code here derives default, predicts repayment, authenticates ownership, establishes independence of counterparties or assigns a score. Historical receipt persistence assumes no chain reorganization or late insertion of earlier evidence. Those require fresh replay.

## Reproduce

Run the [ordinary Lean checks](README.md#reproduce) and then the independent replay comparison.

    python credit_checks.py

The second command compares Lean with Python over all 10,000 length-four histories of a ten-event alphabet. It checks aggregate advances, principal credits, outstanding principal, individual balances, remaining charges, allocation by funding output and payment receipt use. It includes a shared receipt across loans, rejected over-allocation, duplicate activations, principal-only and fee-only events and collateral moves. This is a finite comparison against an independent calculation. There is no Rust implementation of this proposal under test.
