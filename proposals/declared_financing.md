# Optional financing declarations for BitAid

**Discussion proposal for FaithStandard, Claude and Neon.** This draft adds a way to disclose external financing. It changes no current eligibility, seizure, payment or credit rules. Start with arbitrator case units under §10.2. The same record could later describe responder backing and insurer capital, with separate rules for each role.

## What a lender could see

Before financing an arbitrator, a lender wants to know how much declared principal is still open, which payments come due together, whether earlier loans were repaid, and how much work the operator has actually done. A funding output proves an amount is present. It cannot say who bears the ultimate loss. [The capacity study](../research/arbitration/CAPACITY.md) explains the distinction.

For example, an arbitrator has two earlier loans of 0.020 and 0.015 BTC. Evidence establishes that 0.008 BTC of the first principal was repaid. The dashboard shows 0.027 BTC open. A proposed 0.025 BTC advance would raise that to 0.052 BTC. The lender can see the effect before committing. A second pending offer must not appear as disbursed money.

## Put a short commitment beside the funding

1. The borrower and lender agree on a canonical public declaration. Each signs it with a role-specific key. A declaration references the borrower's established BitAid role key and the lender's persistent pseudonymous key. Both can sign remotely. The operator chooses disclosure per loan.
2. Commit the declaration digest in an existing anchored record where the format allows it. A compact, domain-separated funding tag can carry the digest when building a new funding transaction. A separate anchored record can attach to an existing output. Specify the exact encoding and relay cost before adopting either path.
3. Avoid a circular transaction ID. For an in-transaction commitment the signed terms identify the network, unique loan ID, intended output index, script and value. After confirmation bind the matching transaction ID and index in a signed activation receipt. For an existing output include its outpoint directly. One loan ID gets one activation. A copied commitment alone cannot activate it.
4. Publish the machine-readable declaration and receipts on BCAEN with redundant retrieval. The chain fixes ordering and commitments. A hash alone cannot populate a dashboard. Extended agreements may stay encrypted and be disclosed directly to prospective lenders. Private terms cannot contribute to a public total unless the corresponding summary fields are disclosed.

No change to the escrow spending paths is implied. A lender gains neither a withdrawal key nor a claim ahead of a seizure. A debt can outlive the original output.

## Minimum public record

| Field | Example or rule |
|---|---|
| Identity | Version, network, unique loan ID, borrower role and key, lender key |
| Purpose | Arbitrator case unit, responder bond or insurer backing |
| Funding | Output reference, script and verified amount, principal allocated in integer sats |
| Price | 2,500,000 sats advanced, 10,000 sats interest for the whole term (40 basis points), any additional fees separately |
| Timing | Activation height and explicit due height, e.g. 2,016 blocks later. Block time varies. |
| Repayment | Scheduled principal, interest and fees, agreed destination or commitment, and attribution rules |
| Recourse | Declared full, limited with cap, or none beyond the financed asset. Distinguish stated recourse from independently demonstrated recovery. |
| History | Previous event reference, event type, sequence number, signatures, evidence references and funding links |

Use a fixed-term, single-disbursement loan for the first version. Quote total sats due as well as the rate and its time basis. In the example, 2,510,000 sats are due before separate fees. One operator may have many loans. One loan may finance part of one output. Multiple declarations may split an output only up to its verified value. Unexplained funding remains of unknown origin.

## Replay and accounting

- Order confirmed events by block, transaction position and event index. Expose the network, last fully processed height and freshness. Show pending, confirmed and disputed events separately. Rebuild on reorganization. Check signatures, predecessor, network and event identity before changing balances.
- An offer or signed declaration alone adds zero active principal. Activation needs the agreed evidence of disbursement and the matching confirmed output. Distinguish a declaration attached later from one committed at funding. Never backdate a late disclosure in the historical view.
- Record every principal credit once. Use a unique payment outpoint and match its amount and agreed destination to one obligation. Separate principal from interest and fees. A mutually signed receipt for a private payment is a different evidence class. Label it as acknowledged and do not count it a second time when an on-chain proof arrives. Prefer on-chain payments only in the first version.
- Show a confirmed payment to the pre-agreed destination even if a lender refuses to acknowledge it. For the first version use a distinct designated output per payment and reject ambiguous allocations. Flag conflicting records for inspection. Do not silently erase the debt, over-credit it or convert an unsupported allegation into a permanent default.
- Display the unpaid amount and due height. After maturity show **past due in the available record**. Retain the lateness history if paid later. A dispute, missing archive, amendment, write-off or refinance is a separate event. No automatic fraud finding, labor penalty or seizure follows. A loan closes as repaid only when all required amounts are covered.
- A re-lock changes the funding reference. It creates no fresh loan or repayment. Release, consumption of collateral and repayment are distinct. Retain the original obligation and show whether the funding output is still live. If refinanced, link both loans and reduce the earlier balance only by an established credit. Keep rollover volume separate from new cash.
- Preserve two independent numbers. **Declared debt** follows principal outstanding even after the collateral moves. **Declared financing of a live output** is limited by the actual output and the verified allocation. Do not infer the origin of change or treat repayment as proof of the source of replacement capital.

## Underwriting view

Show totals by operator and role with a timeline of simultaneous loans, new advances and renewals, principal still open, peak exposure, amounts due over upcoming block windows, oldest unpaid obligation, late payments and concentration by disclosed lender. Present transaction-confirmed, mutually acknowledged, disputed and unavailable records separately. If a known record cannot be fetched, identify the gap and last complete snapshot. Never display missing history as zero debt. A missing advance can understate the balance and a missing repayment can overstate it. With a known gap, label the current total incomplete in either direction. Show the previous complete total with its height, and recompute from the earliest affected event when the gap is filled.

Lenders can compare these records against fees earned, final rulings, reversals, actual losses, outstanding assignments and capital release times. Each lender sets its own pricing and decides which evidence to accept. Do not create a protocol credit score, an automatic right to funding, or a labor or admission bonus for borrowing. Two loan offers based on the same snapshot can both be approved before either confirms. Recheck exposure at disbursement. The dashboard cannot guarantee exclusive credit capacity.

For blind arbitration, quote an operator or eligible class of work before the draw using only fields already permitted at that stage. Disclosure must not reveal the caller, location, footage, individual ballots or confidential case ID. An interested lender cannot use the record to pick judges. If a declared agreement is itself case underwriting, apply §10.2's existing conflict, sponsor, personal-fraction and dedicated-output rules. Calling it a loan does not exempt it.

## Limits and review questions

A public lending graph links keys, transactions and business relationships. Explain this before opt-in. Repayment to a known destination establishes a transfer, without proving who ultimately financed it. Related parties can manufacture turnover, settle privately or omit liabilities entirely. An operator can use other identities. Disclosure can improve the pricing of declared activity even though total leverage remains unknown.

Before activation, test duplicate events, cross-network records, attachment after funding, multiple loans on one output, fee-only payments, payout reuse, late and partial repayment, disputes, simultaneous offers, refinancing, re-locks, lost archives, reorganizations and two lenders controlled by one operator.

1. Can the existing funding metadata carry a versioned digest without changing transaction layout? Compare the separate anchor if space is unavailable.
2. Which fields must be public to support a useful aggregate, and which may remain lender-only?
3. What common payment identifier prevents a private receipt and a later public transfer being credited twice?
4. When does external finance fall under the existing sponsor restrictions, and how should a conflict discovered after a blind draw be handled?

Keep the proposal optional and separate from any implementation until these choices are reviewed.
