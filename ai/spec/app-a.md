# Bitaid Specification

[HTML source](https://bitaid-whitepaper.pages.dev/bitaid_v6_specification.html#app-a) · [Document index](https://bitaid-whitepaper.pages.dev/llms.txt)

<a id="app-a"></a>

## Appendix A — Protocol Parameter Reference

Parameters marked *deflating* follow the 20% annual nominal schedule computed from Bitaid’s application-layer genesis block height. Parameters marked *calibrated* are set at genesis and adjustable only through the governance-free fork mechanism ([§15](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s15)). Block counts for protocol windows are Bitcoin block heights (~10 minutes per block), the clock of the anchored event log ([§7](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s7)); script timelocks are stated in wall-clock time with a block count per chain ([§3.4](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s3-4)).

**Which parameters bear the load.** Not every number below matters equally. The security argument depends on a few: the ⅔ labor-qualified invariant, the stake-above-exposure gate, 90-day seasoning, the roughly 97% break-even set by the penalty and momentum rules, the review sampling rate, and the 80% eligibility floor. Changing one of these changes what an attack costs, and each should move only with simulation behind it. Others are expected to be found by the market and can be tuned freely: fee levels, outcome bucket sizes, offer sizes, the intervener/documenter split, and insurer layer pricing. The rest are operational windows and floors. A machine-readable copy of this table (the parameter file) accompanies the paper, so that simulations and the reference implementation load the same values.

<a id="bonds-floors"></a>

### Bonds & Floors

Entry cost tracks the liability each role assumes. A caller risks their deposit against a misuse ruling. A responder risks their bond against misuse and bad-faith arbitration, with their physical conduct on camera and subject to arbitration review. An arbitrator risks 2× to 4× the per-case fee, deducted from their bond, on each incoherent vote, compounding up to 32× when errors cluster. An archival node risks proportional forfeiture against a confirmed failure to serve retrieval requests. The ratios are deliberate: caller at 5,000 sat, responder at 0.01 BTC (200×), arbitrator entry bond at 0.1 BTC (2,000×), archival at 0.005 BTC (100×). The caller floor deflates at 20% annually to preserve accessibility regardless of Bitcoin’s price trajectory; service-provider floors carry no deflation schedule, so Bitcoin appreciation passively filters toward professionalisation on the supply side.

<a id="arbitrator-pool-entry"></a>

### Arbitrator pool Entry

The pool is closed by default with a target size equal to the rolling median of active arbitrators over 200 case-event windows. Slots open only on natural turnover (exit, ejection, forfeiture) or sustained demand signal (a week of funded backlog above target after price-out ejection, opening 0.06% of the pool, at least one slot), and by a yearly fresh-entry opening of the same size. Entry operates on three tracks depending on calibration library maturity. Track A (coherence competition, library ≥ 100 cases) requires applicants to answer 15 cases — 10 live shadow votes and 5 canon cases — pay a non-refundable BCAEN participation fee, and lock a scaled intention bond. Track B (invitation) lets proven arbitrators vouch for candidates. Track C (weighted lottery) is a fallback for a launch whose canon holds fewer than 100 cases; under the planned launch it is dormant. The 100-case threshold for Track A activation balances the need for a meaningful calibration library against the risk of prolonged lottery-based entry during genesis.

<a id="arbitration-mechanism"></a>

### Arbitration mechanism

The ⅔ labor-qualified invariant is the core Sybil defence at the panel level: it guarantees that no panel can be majority-Sybil regardless of how many fake identities enter the pool. The 80% coherence threshold is the eligibility floor; with recurrence-weighted penalties, serving pays only above about 97% coherence. Configurable quality settings (coherence threshold, open seat fraction, bond minimum) create a tiered premium service market for adjudication quality. The bond minimum decays at ×0.70 per 144-block interval to prevent deadlock when high settings cannot fill a panel.

<a id="fee-market"></a>

### Fee Market

The mechanism adapts EIP-1559: the fee follows the funded backlog against a target of one day of capacity, once every 18 blocks, by at most 2.5% a step, with the upward step halving for each further week of unbroken congestion, so a long shortage cannot lift it past about 16× where it started. Falling, it stops at the reference fee (the median of the last 100 cleared cases) unless the active queue is empty. Cases posted below the prevailing fee wait in a standby queue as standing bids and are heard when the fee comes down to them, before their refund height. The 36-block price-out grace window ensures the active queue is a clean demand signal: every case in it at block H is fundable at fee(H) (simulations: Appendix B.11).

<a id="forfeiture-flows"></a>

### Forfeiture Flows

Apply §12 in order. Restore losses, pay vindicated dissenters and outstanding panel fees, fund retention and assign the residual. Reviewers receive no share of a seizure for their finding.

<a id="network-routing"></a>

### Network & Routing

Dead-end scoring enforces liveness without a relay bond: nodes that fail to propagate see reduced routing priority and eventual exclusion. The thresholds (0.3 for deprioritisation, 0.6 for exclusion) use rolling windows and count only failures after a signed receipt, so a network split is not scored and an excluded node can recover through probation. Grid cells at H3 resolution 7 (~5 km², ~1.4 km edge) balance geographic precision against propagation overhead.

<a id="evidence-bcaen"></a>

### Evidence (BCAEN)

Chunk size at 256 KB provides standard-definition footage intervals.

| Parameter | Value | Unit | Section | Notes |
| --- | --- | --- | --- | --- |
| BONDS & FLOORS |  |  |  |  |
| Caller deposit floor | 5,000 | satoshis | §2.2 | Deflating; offsets Bitcoin appreciation 10–30%/yr |
| Responder bond floor | 0.01 | BTC | §2.2 | Fixed in BTC terms; rises in fiat as Bitcoin appreciates |
| Arbitrator entry bond (minimum) | 0.1 (provisional) | BTC | §2.2, [§10.2](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-2) | Once per arbitrator; Sybil cost and backstop for findings after a unit’s release; entry via merit competition; Track C lottery genesis only |
| Archival bond floor | 0.005 | BTC | §2.2 | Base minimum; scales linearly with declared capacity |
| Caller floor deflation rate | 20% | per year nominal | §2.2 | Calibrated; offsets Bitcoin historical appreciation 10–30%/yr |
| Bond lock window (winner) | 48 | hours | §10.3 | Failure passes slot to next highest scorer |
| ARBITRATOR POOL ENTRY |  |  |  |  |
| Pool target size window | 200 | case-event windows | §10.3 | Rolling median of active arbitrator count; pool closes at target |
| Undersupply queue threshold | 1,008 | consecutive blocks (~1 week) of backlog above target (B > T) | §10.3 | Opens 0.06% of the active pool, rounded down, at least one slot; resets if the backlog falls to target first |
| Calibration library threshold (Track A) | 100 | verified cases | §10.3 | Below: Track C lottery. At or above: Track A coherence competition |
| Participation fee (Track A) | Market bid/ask | BTC, non-refundable | §10.3 | Paid to BCAEN archival node. Funds indefinite calibration case hosting |
| Intention bond scaling | 0.1 BTC × n^0.5 (intention bond × √(applicants per seat)) | n = applicant count | §10.3 | Refunded to losers; winner excess above 0.1 BTC refunded at lock |
| Competition window (Track A) | 48 h submission; closes when live cases close | hours | §10.3 | Highest weighted score wins; ties broken by block-hash draw |
| Cases per competition set | 15 (provisional) | live + canon cases | §10.3 | 10 live shadow votes + 5 canon cases, equal per-case weight (⅔ / ⅓) |
| Invitation issuer threshold (Track B) | 50 cases, 90% coherence | lifetime | §10.3 | One outstanding invitation at a time; inviter coherence penalty on invitee misconduct |
| Lottery weight cap (Track C) | 3× | minimum bond | §10.3 | Genesis fallback only; retires when calibration library ≥ 100 cases |
| Review acceptance window | 144 (provisional) | blocks | §10.3 | A drawn reviewer accepts or posts a replacement fee; silence counts as a declined assignment |
| Review replacement fee | Prevailing arbitration fee, ×1.0625 every 18 blocks until taken | per seat | §10.3 | Paid by the leaver to a replacement drawn blind from those who offered |
| Inactivity flag threshold | > 80% | declined over 30 windows, min. 5 cases | §10.3 | Bond retained; slot opens. Fires only when avg queue depth > 0 |
| ARBITRATION MECHANISM |  |  |  |  |
| Labor-qualified panel share | ⅔ minimum | of panel | §10.2 | Protocol invariant — cannot be reduced by any configuration |
| Labor-qualified threshold (coherence) | 80% (default) | lifetime coherence | §10.2 | Minimum 10 cases required. Configurable 80%–99% at escrow construction |
| Open seat fraction | ⅓ (default) | of panel | §10.2 | Configurable to 0 at escrow construction. Cannot exceed ⅓ |
| Quality config fallback window | 72 | hours | §10.2 | Uncleared non-default config resets to 80% / ⅓ defaults automatically |
| Quality config fee | Market-clearing differential | ad hoc, requesting party | §10.2 | Not drawn from shared escrow; paid from requesting party’s own capital |
| Minimum arbitrator entry bond (custom) | 0.1 BTC (default) | BTC | §10.2 | Configurable upward, uncapped. Filters eligible pool by entry-bond size |
| Bond minimum decay rate | ×0.70 | per 144-block interval | §10.2 | At 144 blocks (~day 1) and 288 blocks (~day 2). Floor: max(result, 2 × case value, 0.1 BTC) |
| Seasoning ramp | 90 | days | §10.2 | labor_score × min(1, days/90) |
| Penalty range | 2× – 4× | per-case fee, deducted from bond | §10.4 | Scales with dissent isolation and appeal tier |
| Momentum decay λ | 0.99 per case (provisional) | half-life ~69 cases | §10.4 | Each incoherent vote adds its isolation weight to D |
| Momentum multiplier | 2^D, capped at 32× (provisional) | × isolation penalty | §10.4 | Break-even ~97% coherence; D ≥ 3 triggers review of recent cases |
| Vindication share | 50% (provisional) | of the wrong majority’s penalties | §10.4 | Plus refund of the dissenter’s penalty and the case fee |
| Challenge bond | 3× case fee (provisional) | per challenge | §10.4 | Re-roll within the escalation window; staged review after settlement |
| Deemed-consent close | 48 hours after an 80% attending vote with no escalation | oracle attests the attending vote | §9 | No panel, no fee; a vote below 80% escalates automatically to 3 arbitrators |
| Responder penalty tiers | Lapse 25% / misconduct 100% / bannable 100% + exclusion | of bond and layer 0 | §11 | Routine fees use dedicated fee reserves or personal funds. Misconduct and bannable findings drain personal backing and the eligible layer 0 share. |
| Lapse recurrence | 25% × 2^(L−1), L decaying 2% per incident (provisional) | rounded to the nearest of 25 / 50 / 100% | §11 | A third lapse soon after reaches the misconduct tier |
| Intervener pool weights | Key 2, contributing 1, no contribution 0 (provisional) | per intervener | §11 | Independent or same-kind interventions equal; documentation pool split equally |
| Harm-to-party forfeiture | 25% / 50% / 100% by harm and fault | of bond + layer 0 | §11 | Drawn from layer 0 first; repair to the harmed party paid first |
| Auto-join scene radius | About 300 m (provisional) | from the alert location | §3 | Later acceptors inside it fill empty seats; a seat is kept once taken |
| Announcement validity | Within 10 seconds of the act (provisional) | per announced act | §11 | Must name the act and be acknowledged; standing warnings do not count |
| Injured-party extension | Up to 7 days (provisional) | per injured signer | §9 | Deemed consent waits for an injured signer’s ballot; their escalation window runs to the same point |
| Ballot accuracy factor | Multiplies ballot weight; neutral 1 until 5 tested ballots (provisional) | per responder | §9 | Measured only on cases ruled independently of the ballots (escalation or review); no monetary penalty |
| Appeal panel sizes | 3 / 7 / 15 / 31 / 63 … | arbitrators | §10.5 | Doubling, no fixed cap; ⅔ supermajority at every tier |
| Escalation window | 48 | hours | §10 intro | After attending-only verdict; escalates entire dispute |
| Incident refund locktime | 90 days (provisional) | after acceptance | §3.4 | ~129,600 Liquid / ~12,960 Bitcoin L1 blocks; pre-signed at acceptance |
| Bond fallback timelock | 365 days (provisional) | from bond creation | §3.4 | Operator’s wallet alone; bonds renewed by re-posting |
| Auto-accept release / joining window | 120 seconds (provisional) | after acceptance | §5.2 | Withdraw at no cost; responders accepting within it form one incident set |
| Seat classes | Set by the caller’s policy; none by default | in the template, at registration | §3 | At least max(1, floor(n/4)) open. Higher bars relax under §§3.6 and 5.2. |
| Link stake, receiving link | 20,000 sats, or any protocol output of the key | per link key | §7.1 | Prices an identity, not a message; a registered offer or bond already covers it |
| Link stake, relaying Core | 1,000,000 sats | per Core key | §7.1 | A Core carries others’ traffic |
| Links per key | 2 | at once | §7.1 | A connection storm needs a stake for every two links |
| Proof window | 30 seconds | from the challenge | §7.1 | Long enough for a phone over Tor |
| Ban after link abuse | 1 hour | per key | §7.1 | Refused, not slashed: link abuse leaves no proof a third party can check |
| Signing delegate bond | > value of escrows signed for | per delegate | §3 | Stake above exposure applied to BCAEN signing delegates; silent ones repay the caller’s lost deposit in equal shares (B.4) |
| Apprehension share, package 01 | 0–50%, default 50% (provisional) | of the package reward | §3.6, §11.4.1 | Never above protection. Tiers of 10%, 50% and 100%; a completed transfer splits 67/33 |
| Outcome buckets per split | 10% steps (≤3 signing responders), 20% steps (4–5) | per continuous split | §3 | At most 5 signing responders in the default layout; larger offers use sliced pots ([§11.11](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s11-11)) with up to 10 seats by default, 12 on the caller’s request; see [Appendix B.6](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#b-6) |
| Re-entry lock after forfeiture | 30 | days | §10.2 | After bond forfeiture before re-registration |
| Bond withdrawal delay | 90 | days | §10.8 | From last case close; extended by active retroactive review |
| Early release minimum floor | 30 | days | §10.8 | Minimum hold even if all cases audited and cleared |
| FEE MARKET |  |  |  |  |
| Fee step | up to ±2.5% | every 18 blocks (~3h) | §10.6 | 2.5% × clamp((B − T)/T, −1, 1): B the active queue’s weighted backlog, T one day of capacity |
| Long-shortage halving | ÷2 | per further 1,008 blocks with B > T | §10.6 | The upward step halves each week the backlog stays above target; resets below it; caps any shortage at about 16× |
| Slot-open queue trigger | 1,008 | consecutive blocks (~1 week) with B > T | §10.6 | All cases in queue must be fundable at prevailing fee; opens 0.06% of the pool, at least one slot |
| Reference fee | median of the last 100 cleared cases | sats | §10.6 | The fall stops here unless the active queue is empty |
| Fresh-entry opening | 0.06% | of the active pool every 52,560 blocks (~1 year) | §10.3 | Rounded down, at least one slot, whatever the queue; won by the same competition |
| Price-out grace window | 36 | blocks (~6h) | §10.7 | Top up or the case moves to the standby queue as a standing bid; heard when the fee falls to it, before its refund height |
| Genesis starting fee | 0.0002 BTC per seat (provisional) | BTC | §10.6 | Calibrated genesis parameter; not a permanent constraint |
| Priority fee | Voluntary, non-refundable | either party | §10.6 | Affects queue order only; does not affect arbitrator selection |
| FORFEITURE FLOWS |  |  |  |  |
| Retroactive review dissent threshold | 40% flag / ⅔ overturn, 80% expel | flag rate / of all three panels’ votes | §10.3 | Triggers automatic re-review; no individual submitter |
| Dissent fee | One tier-1 panel fee, paid by the ballot that keeps a class below 80% | per split vote | §9 | Unpaid, the dissent is dropped if the rest are ⅔ of the seats |
| Loser-pays forfeiture | One tier-1 panel fee, pre-signed by every attendee | per ruling against its ballot | §9 | Repays a right dissenter; prices a pair that forces a ruling |
| Ballot weight cap | No ballot above the sum of all others | per attending vote | §9 | A lone attendee is exempt |
| Funder delay charge | One panel fee per signing responder | per cleared funder escalation | §10.3 | Escalating to hold a rival’s bond costs the escalator |
| Review sampling rate (undisputed) | 2.5% / 5% / 10% / 40% at launch; reference 5% / 10% / 20% / 40% (provisional) | per closed case | §10.3 | Case value ≤0.01 / ≤0.1 / ≤1 / >1 BTC; block-hash seeded; P(review ≥1 of n) = 1 − (1 − R)^n |
| All forfeiture: payout order | Restitution, vindicated dissenters, unpaid panel fees, retention, residual | in that order | §12 | Panel never enriched beyond normal per-case fee |
| Caller misuse remainder | Attending responders | pro-rata by merit weight | §12 | Compensation for wasted presence on false alert |
| Responder misuse remainder | Harmed party | caller / competing responder / split | §12 | Arbitration verdict specifies recipient; no victim → dispute fund |
| Retroactive chain fraud remainder | Retention of the cases’ evidence, excess to honest parties | up to 20 years | §12 | Paid from the case’s seizure output (pool + archivists) |
| Overturned verdict | Restitution first | harmed party to the case | §12 | Apply §12 to seized arbitrator bonds. A qualifying flagger recovers its cost and at most one stake (§10.3). |
| Archival failure remainder | Replacement slot costs → replacement node | from the case’s seizure output | §12 | Directly funds replacement node onboarding first |
| Malicious content remainder | Retention of the case’s evidence, excess to harmed parties | up to 20 years | §12 | Paid from the case’s seizure output (pool + archivists) |
| Sponsorship cascade | Sponsor’s buffer pays as the invitee’s forfeiture would | restitution first | §12 | Sponsor’s capital covers the misuse their invitees commit |
| NETWORK & ROUTING |  |  |  |  |
| Dead-end deprioritisation threshold | > 0.3 | ratio / 200 attestations | §5.3 | Signed-receipt failures only; rolling window; probation |
| Dead-end exclusion threshold | > 0.6 | ratio / 200 attestations | §5.3 | Signed-receipt failures only; rolling window; probation |
| Anchor verification default | Local full node | — | §7 | A caller without a node follows its case by headers and proofs from a random sample of bonded workers’ nodes (§7.2); named explorers are an explicit opt-in fallback |
| Grid cell size | ~5 km² (~1.4 km edge) | H3 res 7 | §7 | Alerts propagate to same cell + 6 adjacent hexagons |
| Labor weighting ring | Incident cell + 6 adjacent | H3 res 7 | §6 | Labor recorded per cell; weighed over the ring the alert reaches |
| EVIDENCE (BCAEN) |  |  |  |  |
| Chunk size | 256 | KB | §8 | Standard-definition footage intervals |
| Seizure output fallback | 1, then ~1.25 | year | §12, B.1 | Legacy fixed payments only. Undistributed seizure: the oracle pool with a majority of the parties after a year; the harmed parties’ key after 65,535 blocks |
| Pre-trigger buffer | up to 60 | seconds | §5.1 | Configurable rolling window; Feel Unsafe local-only until panic |
| Offer-linked deterrence factor | 2× (default) | max wrongful gain | §2.3 | Default responder acceptance gate: personal bond + layer 0 buffer ≥ 2× the most the responder could capture; caller may raise, never below 1× |
| Review stage deadlines | Commit before H + 1,008. Reveal before H + 1,152 even when all seats commit early. | per review stage | §§10.3–10.4 | H is the later of final seating and the first matching review relayer declaration. Any review budget is confirmed before the first draw. Include H. Retries preserve the clock. |
| Ordinary arbitrator commit deadline | 1,008 blocks (~1 week) from taking the seat; reveals within 144 blocks of the last commit | per seat | §10.4 | Missed commit: seat forfeited, payer refunded, seat redrawn; missed reveal: incoherent vote. Commit-to-seat time recorded and filterable |
| Arbitrator case unit | 2× (default and minimum), no BTC floor | case value | §10.2 | One per seat, at least twice everything the verdict can move and the seat’s largest penalty; locked while the case is open, through the review draw and any review |
| Bounty pool split | 70/30 (caller-configurable) | intervener / documentation | §11 | Intervener pool by contribution weight (key 2, contributing 1, none 0); documentation pool split equally; each bond paid from one pool; attendees credited as neither receive nothing |
| Merit weight formula | sqrt(stake_ratio) × (0.1 + labor × bounty_factor) × ballot_accuracy | unitless | §9 | labor = seasoned, cell-scoped bounty earned from successful interventions (or documentation); bounty_factor = 1 / local median case bounty; stake_ratio capped at 3×; 0.1 floor |
