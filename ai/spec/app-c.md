# Bitaid Specification

[HTML source](https://bitaid-whitepaper.pages.dev/bitaid_v6_specification.html#app-c) · [Document index](https://bitaid-whitepaper.pages.dev/llms.txt)

<a id="app-c"></a>

## Appendix C — Threat Vector Map

Protocol-layer outcomes. Failed commercial abuse typically forfeits bonds to honest participants and raises local acceptance thresholds. This is not chain re-org or rule change. Tail risk: insurer mispricing (off-protocol).

**Adversary Model**

The protocol is calibrated for commercially-motivated adversaries : opportunistic individuals, small Sybil farms, capital floods, and patient reputation farmers. A nation-state faces the same barrier, which money and patience alone do not cross ([§10.9](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-9)); formal arbitration is a commercial option for parties with existing contracts, not a defence against states.

<a id="s1"></a>

### 1. CALLER-SIDE ATTACKS — Troll alerts, false incidents, zero-cost exits, low-signal stakes

<a id="c1.1-2.2-9-11-troll-false-alert"></a>

#### C1.1 · §2.2, §9, §11 — Troll / false alert

- **Attack:** Caller triggers alert with no real emergency — wastes responder time, farms BCAEN footage, denies service to others in the same grid cell.
- **Primary defence — Stake forfeiture on misuse ruling:** Caller’s deposit seized on a panel finding ([§11](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s11)); attendees may flag misuse but not decide it, and responders who find no incident can fast-track the case ([§9](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s9)). The deposit is locked at acceptance and the pre-signed payout completes on the oracle’s attestation — no court required. Cost per troll alert = stake amount.
- **Secondary defence — Labor + sponsorship revocation:** Confirmed troll rating raises every local responder’s acceptance threshold against the caller. Sponsorship chain ([Foundations §5](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_foundations.md#s5)) is revoked: all dependents lose coverage. Insurer drops coverage on conviction.
- **Residual / limit — One-shot attacks at genesis floor:** Minimum 5,000 sat stake may be below attacker’s cost threshold for a single attack. Mitigated by local operator acceptance thresholds ([§2.2](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s2-2)) which adapt per cell.

<a id="c1.2-3-9-11-non-cooperation-refund-exit"></a>

#### C1.2 · §3, §9, §11 — Non-cooperation refund exit

- **Attack:** Caller refuses to co-sign after getting service, waits out the refund locktime to reclaim stake, obtaining intervention for free.
- **Primary defence — Attending-only vote (load-bearing):** Merit-weighted verdict by physically-present responders overrides caller non-cooperation. An 80% vote with no escalation closes by deemed consent: the oracle attests it and the matching pre-signed payout completes ([§9](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s9)). At acceptance the deposit moves into incident outputs the caller cannot leave alone, so no exit is possible mid-ruling ([§3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s3)).
- **Secondary defence — BCAEN footage evidence:** Multi-source, hash-pinned attendance and outcome evidence makes caller’s denial contradict the documentary record at arbitration.
- **Residual / limit — Low-attendance incidents:** If only one responder attends, merit weight concentrates on a single vote. Caller contesting may escalate to arbitration tier ([§10](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10)) — adds latency and cost but resolves.

<a id="c1.3-5.1-14.3-caller-recovery-address-hijack"></a>

#### C1.3 · §5.1, §14.3 — Caller recovery address hijack

- **Attack:** Attacker compromises caller device or social-engineers the designated recovery address, diverting stake return on incapacitation.
- **Primary defence — The cold wallet commits it:** the recovery descriptor is committed in the template, signed by the caller’s cold wallet at registration, and may belong to a hardware wallet or multisig; the scoped key on the device cannot change it, and the oracle co-signs only transactions that match it. Each case pays a fresh address derived from it.
- **Residual / limit — Cold-key custody:** a compromised device moves nothing on its own ([§14.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s14-3)). A compromised cold wallet is compromised custody, as in any Bitcoin setup; protecting it is the caller’s responsibility.

<a id="c1.4-2.2-2.3-4-sub-threshold-stake-signal"></a>

#### C1.4 · §2.2, §2.3, §4 — Sub-threshold stake signal

- **Attack:** Caller posts only the genesis minimum, sending a weak credibility signal. Not malicious — a market outcome.
- **Primary defence — Per-operator acceptance thresholds:** Each Core operator sets local threshold above the protocol floor. Rolling local median published as advisory. Market clears — no enforcement required.
- **Residual / limit — Insurance as access floor:** Insurer-backed stakes ([§4](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s4)) enable subscribers below personal-capital threshold to access meaningful signalling.

<a id="s2"></a>

### 2. RESPONDER-SIDE ATTACKS — Phantom attendance, vote collusion, witness free-riding, bad-faith intervention

<a id="c2.1-8-11-phantom-attendance"></a>

#### C2.1 · §8, §11 — Phantom attendance

- **Attack:** Responder claims attendance remotely with fabricated GPS metadata and synthetic or replayed footage, claiming bounty without showing up.
- **Primary defence — BCAEN multi-source cross-validation:** Presence must be shown in BCAEN metadata and footage. Hash pre-propagated before upload — fabrication must be consistent across N independent recorders whose hashes are already in gossip.
- **Secondary defence — Ballot fraud + bond forfeiture:** A false claim of presence or credit is fraud under C2.1 Q5: bannable, with the bond and first insurer layer seized. Labor is scored per cell ([§6](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s6)), so it cannot be escaped by relocating.
- **Residual / limit — Hardware attestation gap:** Non-attested GPS modules admit spoofing. Mitigation: insurers require attested hardware for coverage ([§14.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s14-3)) — market pressure toward adoption without protocol-level enforcement.

<a id="c2.2-9-11-attending-vote-collusion"></a>

#### C2.2 · §9, §11 — Attending-vote collusion

- **Attack:** Multiple responders collude to vote against a legitimate caller — deny bounty, assert false outcome, redirect reward to themselves.
- **Primary defence — Arbitration tier escalation:** Caller escalates contested vote to independent arbitrators. BCAEN footage is primary documentary evidence. Colluding responders risk bond and reputation on false assertion.
- **Secondary defence — Supermajority threshold ([§9](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s9)):** Merit-weighted supermajority required. Top-weight attendees alone cannot decide — tiebreaker role for lower-weight attendees prevents capital-only dominance.
- **Residual / limit — Unanimous-attendee collusion:** If every attendee is colluding, the attending vote is captured. BCAEN footage from the caller’s own device and any admissible outside sources enables arbitration tier to override attending verdict.

<a id="c2.3-9-11-witness-free-rider-capture"></a>

#### C2.3 · §9, §11 — Witness free-rider capture

- **Attack:** Low-bond witnesses outnumber actual interveners, vote in attending tier to deny rewards to those who acted and claim bounty for themselves.
- **Primary defence — Weight by bond × labor, not count:** weight = sqrt(stake_ratio) × (0.1 + labor_factor × bounty_factor) × ballot_accuracy. Witnesses without significant bond and labor history carry marginal weight — head-count alone cannot capture.
- **Secondary defence — Pay follows recorded acts:** Pay comes from the acts each attendee is shown doing (C2.3): interveners from the 70% pool, documenters from the 30%. Presence without contribution earns nothing, however many ballots it casts.
- **Residual / limit — Witnesses as evidence layer, not voters:** Emergent witness role flows through BCAEN footage as evidence, not through governance votes with meaningful weight. Closes the free-rider vector without formalising a witness role.

<a id="c2.4-11.6-misdirected-force"></a>

#### C2.4 · §11.6 — Misdirected force

- **Attack:** Responder uses force against someone who was no threat, for ends other than aid (punishment, torture, coerced confessions or information, a killing), after the threat was suppressed, or at obvious risk to bystanders, or holds someone beyond need or past the endpoint (the failures [§11.6](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s11-6) names). The measure is the canon’s directionality, not any statute’s proportionality, and the caller carries none of it: the alert set an endpoint and a price, nothing about how far force may go, so each episode is the responder’s own act. When caller and responders partially collude (C1.2, C2.2, C2.3), the attending-only vote can be captured — but coherent BCAEN evidence from attendees and third parties is the arbitrator’s leverage. The arbitrators rule on the documentary record, not on claims. Forged accounts cannot survive adversarial review of what the footage actually shows. This is why the evidence layer ( [§8](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s8) ) and the arbitration layer ( [§10](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10) ) are designed together: the first produces incontestable record, the second adjudicates from it.
- **Primary defence — Bond forfeiture + arbitrator sanction:** BCAEN footage documents the intervention itself. The panel answers the C2.4 predicates and the tier table sets the penalty, charged to the responder’s bond and insurer only.
- **Residual / limit — RESIDUAL RISK:** The protocol judges only under its canon and neither enforces nor shields from local law. Whether a local court also judges the act is the responder’s own exposure, to price and to insure ([§14.4](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s14-4)); jurisdiction-specific reference in the responder app ([§5.2](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s5-2)) is advisory only.

<a id="s3"></a>

### 3. SYBIL ATTACKS — Identity flooding, reputation farming, cross-role escalation, geographic laundering

<a id="c3.1-2.2-10.7-bulk-caller-sybil-farm"></a>

#### C3.1 · §2.2, §10.7 — Bulk caller Sybil farm

- **Attack:** Thousands of caller identities created to flood alerts, exhaust responder attention, manufacture reputation for later deployment.
- **Primary defence — Stake lockup per identity + tx fees:** Every identity requires its own stake UTXO, locked through the 90-day hold. Cost scales linearly with identity count regardless of attack success: N identities = N× capital locked, plus N× the fees each one’s misuse forfeits.
- **Secondary defence — Queue weight by responder legitimacy ([§10.7](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-7)):** Only seasoned responders count toward a case’s legitimacy weight, and unseasoned ones neither add nor dilute it, so manufactured accounts cannot force arbitration slots open.
- **Residual / limit — Geofenced gossip bounds blast radius:** Sybil alerts in one cell do not flood distant cells. Local operators can raise thresholds during flooding events. Local cleanup, not global impact.

<a id="c3.2-6-10.3-cross-role-labor-transfer"></a>

#### C3.2 · §6, §10.3 — Cross-role labor transfer

- **Attack:** Build cheap responder labor on low-stake calls, then exercise it to influence arbitrator panels or earn large bounties in other roles.
- **Primary defence — Role-locked labor (per-role):** Responder reputation ≠ arbitrator eligibility. Arbitrator coherence ≠ responder weight. Caller clean history ≠ vote weight. Each role: independent bond, independent case history, independent seasoning.
- **Residual / limit — Three separate expensive operations:** Farm must execute in parallel in each role it wants to compromise. Breaks a whole class of escalation attacks present in “universal reputation” designs.

<a id="c3.3-6-10.3-geographic-labor-laundering"></a>

#### C3.3 · §6, §10.3 — Geographic labor laundering

- **Attack:** Build responder reputation cheaply in low-activity permissive cell, then exercise that weight in high-value disputes in a distant active cell.
- **Primary defence — Grid-cell-scoped responder reputation:** Responder reputation accumulates within the grid cells where incidents occurred. Cell A history does not transfer to cell B disputes. Attacker must farm in each target cell independently.
- **Residual / limit — Arbitrator reputation is deliberately global:** Arbitrator coherence draws on network-wide case history — and arbitrators are spread globally, unlike the local parties to an incident, so collusion is not local. Two reputations, non-transferable.

<a id="s4"></a>

### 4. ARBITRATOR ATTACKS — The hardest surface — pool flooding, verdict corruption, patient infiltration, appeal abuse

<a id="c4.1-10.2-10.3-capital-flood-buy-majority"></a>

#### C4.1 · §10.2, §10.3 — Capital flood — buy majority

- **Attack:** Attacker posts very large arbitrator bonds to dominate panel selection by raw bond weight, corrupting verdicts they are selected for.
- **Primary defence — Closed pool with merit-based entry:** Pool closed by default. Entry requires winning a slot via Track A (coherence competition + non-refundable BCAEN fee), Track B (invitation from 50-case/90% arbitrator), or Track C (lottery). Capital cannot guarantee entry; work determines selection.
- **Secondary defence — Blind taking + stake above exposure:** Seats are taken blind, ties drawn by block hash. Each seat is backed by the arbitrator’s own case unit of at least twice the case value. ⅔ labor-qualified invariant is fixed. Open ⅓ configurable to 0. Entry-bond minimum rises; the unit never falls below twice the case value.
- **Residual / limit — Pricing inversion is the deterrent:** Arbitrators are paid when right and lose 2–4× the fee when wrong, compounding up to 32× for a pattern. A capital flood faces bond erosion if it votes against the honest labor-qualified majority.

<a id="c4.2-10.3-10.8-patient-labor-farming"></a>

#### C4.2 · §10.3, §10.8 — Patient labor farming

- **Attack:** Attacker creates arbitrator accounts and votes honestly for months to reach labor-qualified status, then deploys for targeted verdict corruption.
- **Primary defence — Closed pool + slot competition ([§10.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-3)):** Pool closed by default. Entry requires winning a slot via Track A (coherence competition + non-refundable BCAEN fee per identity) or Track B invitation. 1,000 Sybils = 1,000 non-refundable fees.
- **Secondary defence — Seasoning + 90-day exit delay ([§10.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-3), [§10.8](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-8)):** labor_score × min(1, days/90) discount. Rapidly-built history down-weighted. Voluntary exit: mandatory 90-day hold. Active fraud review extends hold. Bond present to seize — cannot farm and exit.
- **Residual / limit — Mechanism converts attacker into arbitrator:** An attacker who votes honestly long enough to pass calibration IS voting honestly. The only way to deploy is to betray calibration, which immediately removes them.

<a id="c4.3-10.2-10.4-coordinated-voting-bloc"></a>

#### C4.3 · §10.2, §10.4 — Coordinated voting bloc

- **Attack:** Multiple accounts controlled by one operator vote identically on contested cases, appear labor-qualified from manufactured correlated history.
- **Primary defence — Closed pool + calibration injection:** Pool closed by default — bloc must win slots via Track A competition against calibration cases ([§10.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-3)). Accounts that collude on real cases must also score honestly on calibration to enter.
- **Residual / limit — Coordinated dissent is self-punishing:** Each dissent from the bloc exposes the attacker to the incoherence penalty (2–4× the fee, compounding up to 32×). Voting together risks detection via calibration case scoring ([§10.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-3)).

<a id="c4.4-10.4-10.6-fee-market-capture-low-bidder"></a>

#### C4.4 · §10.4, §10.6 — Fee-market capture (low-bidder)

- **Attack:** Attacker bids zero or minimal fees to win every arbitrator seat on price, driving out honest arbitrators with real opportunity costs.
- **Primary defence — Penalty market inversion:** There is no bid-ask market for arbitrator seats. Arbitrators ARE paid normal per-case fees when coherent — and PENALISED 2–4× when incoherent, compounding up to 32× for a pattern. Inverts the capture logic.
- **Residual / limit — Core insight, protected by layers:** The asymmetric incentive only holds if the honest majority is present, uncor-related, and not outnumbered — which is what C4.1, C4.2, C4.3 collectively ensure. The layers protect the alignment.

<a id="c4.5-10.3-12-fabricated-incident-chain"></a>

#### C4.5 · §10.3, §12 — Fabricated incident chain

- **Attack:** Attacker controls caller + responders + complicit arbitrators to manufacture a fake incident and extract funds from the escrow through apparently legitimate arbitration.
- **Primary defence — Automatic retroactive detection:** 40% dissent → flag for urgent re-review. Staged review (scaled under §10.3, at least 80% and at least 24 matching fault votes) for confirmed fabrication. All stakes in chain forfeited. Apply the case-specific §12 priorities.
- **Secondary defence — Passive statistical detection:** Each closed case is drawn for review with probability R (2.5%+ at launch, by value); 40% dissent → flag; at least 80% and 24 matching fault votes. No individual submitter needed. Detection compounds: 53% after 30 fake cases.
- **Residual / limit — Time becomes attacker’s liability:** Each fake case may later be reviewed via calibration injection. The farm cannot predict which cases or when. Forfeiture pool grows with operation size. Patience flips into vulnerability.

<a id="c4.6-10.4-10.5-appeal-inflation-dos-by-escalation"></a>

#### C4.6 · §10.4, §10.5 — Appeal inflation / DoS by escalation

- **Attack:** Losing party appeals repeatedly to drain opponent’s resources via bond contribution required per appeal round, or to fish for a favourable panel.
- **Primary defence — Escalating appeal fees + panel size:** Appeals are paid re-rolls, +25% per tier. Re-rolls: 3 → 7 → 15 → 31 → … Each round costs more in fees and arbitration time than the last. Self-deterring against frivolous escalation.
- **Residual / limit — Deep-pocket attacker can still escalate:** For sufficiently well-funded adversaries, escalation cost is tolerable. Uncapped re-rolls at ⅔ supermajority reach ever larger, less pollutable panels.

<a id="c4.7-4-10.2-10.3-self-sponsored-sybil-arbitrator"></a>

#### C4.7 · §4, §10.2, §10.3 — Self-sponsored Sybil arbitrator

- **Attack:** Attacker backs their own Sybil arbitrators with buffers from shell entities, hoping capital buys seats.
- **Primary defence — Capital buys no seats:** Buffers carry zero weight; seats are taken blind and drawn by block hash. Each seat needs an independent case unit of at least twice its authority. Enforce §10.2 sponsor limits and disclose the personal share.
- **Residual / limit — Entry is by competition, not capital:** Each Sybil must still win a coherence competition against the canon, serve probation and season for 90 days. Capital only adds what the attacker can lose.

<a id="c4.8-14.3-b.4-mass-compromise-of-arbitrator-devices"></a>

#### C4.8 · §14.3, B.4 — Mass compromise of arbitrator devices

- **Attack:** Malware spread across many arbitrators’ nodes casts votes in their names on many panels at once, buying verdicts without buying seats, or casts incoherent votes to burn honest arbitrators’ bonds and clear seats for its own; the owners’ bonds pay for it, the attacker spends nothing.
- **Primary defence — Two devices per arbitrator:** an arbitrator’s scoped key is 2-of-2 of its node and a second device, for its bond’s scoped leaf and for seats and votes in the log (B.4), so a vote needs two independent machines compromised per seat. Single-purpose nodes, signed reproducible builds and no silent updates ([§16](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s16) A) narrow the common-mode risk.
- **Residual / limit — Common software, one agent, injected evidence:** a flaw shared by both devices’ software, or one AI agent controlling both keys, defeats the split, and an AI judge can be steered by instructions planted in the evidence it reads (prompt injection); an independent second client and model reading the same evidence is much harder to steer the same way at once. Diverse clients and staged updates limit how many seats one flaw reaches, and wrong verdicts remain open to review and appeal; the operator’s bond pays for its own setup’s failures.

<a id="c4.9-3.3-b.1-b.3-capture-of-the-signers-the-signing-service-pattern"></a>

#### C4.9 · §3.3, B.1, B.3 — Capture of the signers (the signing-service pattern)

- **Attack:** An attacker takes over the machinery that decides what gets signed rather than the keys themselves — a threshold of the oracle pool’s members, or the software they run — and has it sign whatever moves funds to the attacker. This is the pattern of the largest exchange theft on record (October 2026, as reported): a compromised internal signing service had a hot wallet’s key authorise a delegation that turned the wallet into the attacker’s sweeping program for hours, including deposits arriving after the theft.
- **Primary defence — The deciders hold no standing authority over most funds:** Bitcoin outputs carry their spending conditions from creation; nothing can be signed into running new code, and each signature commits to one transaction’s outputs. Ordinary incident payouts use the parties’ pre-signed outcomes; the attestation chooses one of them and cannot add another. Ordinary bond and funding leaves need the owner’s scoped or cold key besides the pool. The §12 fraud distribution keeps its independent archivist requirement. The exception is the two-door distributions of B.1 — A’s stall payout, its insurer layer-0 child and distribution from §10.8 holdings: a preferred quorum (⌈3N/4⌉ of the pool) acting alone, or an ordinary quorum colluding with a committee threshold, can spend them, and honest signers sign only what their own replay of the log calls for. Existing owner signatures, where required to enter a holding output, remain necessary.
- **Secondary defence — Silence is counted:** A pool member or archivist that withholds a signature the log calls for is counted toward the inactivity ratio ([§10.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s10-3)), so shielding a culprit is public and costs the seat; a bond seized without a confirmed review and never moved returns to its owner after 12,960 blocks.
- **Residual risk — One sweep of what is committed to the captured keys.** The two-door scripts check signatures. They cannot check whether a case exists or whether the distribution is due. A preferred quorum can redirect all exposed funds under its key. An ordinary quorum needs the corresponding committee threshold for each output. Count three sources of direct exposure across cases:
  1. Unspent two-door caller funding outputs, including the deposit, bounty and caller’s own reward, even with no open alert.
  2. §10.8 entry-bond holdings spendable under those keys, including holdings reachable through still-valid pre-signed seizures with the required co-signatures.
  3. The fixed layer-0 amounts reachable through insurer pre-signed parents for those funding versions, including any unspent protected children’s inputs. Count each source once. An older authorization remains exposure while it can still be exercised on chain.The insurer’s remaining capital and change are outside these paths. The pool cannot rewrite an insurer’s pre-signed parent or freely redirect ordinary incident pots, conditional bounties or completion rewards. A captured attestation quorum can still choose a wrong pre-signed outcome, and withholding signatures can delay settlement. The exposure spans all still-spendable commitments to the affected keys, including surviving earlier generations if those keys are compromised. A sweep is visible and insurers can stop new commitments. Visibility neither revokes outstanding signatures nor limits the coalition to one transaction. The fallback share in B.1 may give no advance warning.

<a id="s5"></a>

### 5. NETWORK & INFRASTRUCTURE ATTACKS — Gossip forgery, eclipse, GPS spoofing, relay subversion, dead-end abuse

<a id="c5.1-7-gossip-alert-forgery"></a>

#### C5.1 · §7 — Gossip / alert forgery

- **Attack:** Malicious relay injects fake alerts into gossip layer without a valid caller stake UTXO or signature — flooding peers, manufacturing incidents.
- **Primary defence — Cryptographic alert signing:** Every alert signed by caller private key and cryptographically linked to live stake UTXO. Any receiving Core verifies before acting. Forgery fails at first honest Core regardless of relay count.
- **Residual / limit — Low-cost — first honest peer filters:** Verification is fast, local, and deterministic. Forged alerts do not propagate past their originating relay. Persistent forgers accumulate dead-end score and are ejected.

<a id="c5.2-5.3-7-eclipse-attack-on-caller"></a>

#### C5.2 · §5.3, §7 — Eclipse attack on caller

- **Attack:** Attacker surrounds caller’s Core with malicious peers, preventing honest alert propagation, intercepting metadata, or feeding false network state.
- **Primary defence — Tor routing + Kademlia diversity:** All connections over Tor Hidden Services — attacker cannot identify caller IP. Kademlia DHT provides peer diversity; identity derived from keypair makes targeted sybil peer cluster difficult.
- **Secondary defence — Dead-end scoring ejects silent peers:** Cores that observe no onward propagation from a peer attest to that observation. Accumulating dead-end attestations → deprioritisation and eventual exclusion. Self-healing over time.
- **Residual / limit — Targeted pre-incident eclipse:** A short-window eclipse at the moment an alert triggers could suppress a single incident. 911 fallback call mitigates by providing a non-protocol channel to emergency services ([§5.1](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s5-1)).

<a id="c5.3-5.3-7-dead-end-attestation-abuse"></a>

#### C5.3 · §5.3, §7 — Dead-end attestation abuse

- **Attack:** Malicious peers falsely attest honest nodes as dead-ends to trigger their ejection from peer routing tables, partitioning the network.
- **Primary defence — Attestations are themselves peer-observable:** Cores that consistently attest against peers who provably relayed (verifiable by other peers’ observations) become themselves flagged for divergent attestation — their weight on subsequent attestations diminishes.
- **Residual / limit — Attestation is advisory, not authoritative:** Dead-end score is per-peer heuristic weighting, not global ban. A node flagged by some peers may still serve others. Partitioning attacks require sustained majority control of local peer observers.

<a id="c5.4-8-14.3-gps-spoofing"></a>

#### C5.4 · §8, §14.3 — GPS spoofing

- **Attack:** Caller or responder falsifies GPS coordinates to claim attendance at a remote incident, manufacture a false incident location, or spoof proximity.
- **Primary defence — Multi-source cross-validation:** Multiple independent recorders at same scene. Consistent fabrication across N independent devices, angles, and GPS units scales in difficulty with attendance. Structural — hash pre-propagated before coordination.
- **Secondary defence — Hardware attestation market pressure:** Signed-GPS modules + tamper-evident body cameras. Insurers requiring attested hardware for coverage create market adoption pressure without protocol-level enforcement.
- **Residual / limit — Low-attendance incidents (residual):** Single-responder incidents lack cross-validation. Farm cost (bond, tx fees, Tor identity maintenance) likely exceeds small bounty at scale. Will need empirical monitoring as deflation schedule lowers floor.

<a id="c5.5-7-bootstrap-node-subversion"></a>

#### C5.5 · §7 — Bootstrap node subversion

- **Attack:** Attacker compromises hardcoded bootstrap nodes to partition network, feed false peer lists, or isolate new nodes.
- **Primary defence — Replaceable bootstrap config:** Bootstrap list hardcoded but replaceable via config. No single bootstrap is SPoF. Kademlia DHT self-heals partitions once any honest peer is found.
- **Residual / limit — Cold-start assumption:** New nodes assume at least one honest bootstrap. Config distribution is the governance problem outside the protocol layer.

<a id="c5.6-13.2-payment-rail-compromise-boltz"></a>

#### C5.6 · §13.2 — Payment rail compromise (Boltz)

- **Attack:** Boltz service or Lightning path is compromised / censored / malicious, blocking caller/responder funding or withdrawal flows.
- **Primary defence — Submarine swaps are non-custodial:** Swap linked by hash preimage — no custodian holds funds at any point. Boltz can censor service but cannot steal. Alternative rails (direct L-BTC, on-chain Bitcoin) remain available.
- **Residual / limit — Service dependency, not trust:** Boltz outage degrades UX for Lightning-only users. Protocol remains functional via Liquid or Bitcoin L1 direct. Multi-provider swap market reduces single-point dependency over time.

<a id="s6"></a>

### 6. EVIDENCE & BCAEN ATTACKS — Footage suppression, availability fraud, deepfakes, access leakage, slot collusion, malicious content injection

<a id="c6.1-8-8.9-footage-suppression"></a>

#### C6.1 · §8, §8.9 — Footage suppression

- **Attack:** Attacker intercepts or deletes footage before distribution to remove evidence of misconduct or incident.
- **Primary defence — Hash-first gossip propagation:** SHA-256 hash broadcast over gossip BEFORE upload completes. Integrity fingerprint already distributed to hundreds of nodes before any single copy lands anywhere deleteable.
- **Residual / limit — Hash without content:** Destroying all redundant copies leaves the hash but not the footage. Archival node redundancy target ([§8.3](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s8-3)) makes total loss require compromising every selected slot winner.

<a id="c6.2-8.3-8.5-archival-availability-fraud"></a>

#### C6.2 · §8.3, §8.5 — Archival availability fraud

- **Attack:** Archival node wins slot, collects early payment tranches, then fails to produce footage on later challenges or deletes selectively.
- **Primary defence — Tiered redundancy + spot checks + challenges:** Base slots labor-gated (10-of-30 shards, or 3–5 full copies while a region has fewer than 30 eligible nodes); marginal slots open market. Secret spot checks catch nodes that serve only when watched; failure is confirmed by probes from several regions with a 6-block recovery window (B.5). Self-backup = 3rd layer. Evidence survives at 3 tiers.
- **Residual / limit — Coordinated redundancy failure:** All N selected archivers colluding to fail together is possible but all lose their bonds simultaneously. Cost to attacker: entire redundancy set’s bond sum plus availability score damage.

<a id="c6.3-8-11-ai-deepfake-substitution"></a>

#### C6.3 · §8, §11 — AI deepfake substitution

- **Attack:** Attacker replaces genuine BCAEN footage with AI-generated video showing a different or false outcome at the same scene.
- **Primary defence — Content-addressed integrity:** SHA-256 hash pre-propagated to gossip before any coordination is possible. Any substituted file produces a different hash — detectable by any node. Signed by recorder’s private key.
- **Secondary defence — Multi-angle structural corroboration:** N independent recorders with N different angles make consistent fabrication across all feeds scale in difficulty with attendance — structural resistance to generative attacks.
- **Residual / limit — Single-source incidents:** Incidents with only one recorder lack structural corroboration. Hardware attestation raises the bar significantly (signed chip output). Residual risk on low-attendance low-value incidents.

<a id="c6.4-11-14.1-unauthorised-footage-access"></a>

#### C6.4 · §11, §14.1 — Unauthorised footage access

- **Attack:** Attacker attempts to obtain BCAEN footage without signed consent — state coercion, infrastructure compromise, social engineering.
- **Primary defence — Consent-required access + on-chain audit:** Default: only caller and attendees can access their incident footage. Third-party access requires signed consent transaction. Every access event recorded on-chain for audit.
- **Residual / limit — RESIDUAL RISK:** Protocol does not block court-ordered access — it ensures access is recorded. Key custody by consenting party remains subject to coercion. Consent-sig disclosure is the final gate.

<a id="c6.5-8.3-8.4-archival-slot-auction-collusion"></a>

#### C6.5 · §8.3, §8.4 — Archival slot auction collusion

- **Attack:** Archival nodes collude to submit floor-price bids, exclude honest bidders, or share retrieval workload below the redundancy target.
- **Primary defence — Composite scoring + archival labor gate:** Base slots: bids scored by price × labor score × availability × bond. Fresh nodes can only bid marginal slots. Secret spot checks and independent challenges verify each slot holder; no pooled retrieval possible.
- **Residual / limit — Market-based resistance:** Honest archival node wins on track record. Colluding pool requires coordinating bond and availability history across identities, and every slot holder is checked independently by secret spot checks and availability challenges ([Appendix B.5](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#b-5)).

<a id="c6.6-11-14.4-malicious-bcaen-content-injection"></a>

#### C6.6 · §11, §14.4 — Malicious BCAEN content injection

- **Attack:** Attacker uploads unrelated, copyrighted, or illegal content (worst case: CSAM) with forged incident metadata, weaponising BCAEN as a distribution channel or reputational attack on the protocol.
- **Primary defence — Metadata + fee + arbitration gauntlet:** Upload requires valid stake UTXO and signed alert — metadata forgery is expensive, not free. Each upload pays its own first year of storage, so flooding costs the attacker per upload. Flagged content triggers arbitration review; ruling seizes stake and purges content.
- **Secondary defence — Redundancy slot release on ruling:** Archival bond slots holding purged content are released; content removed from redundancy set across all archivers. Hash record persists as audit trail showing removal was properly adjudicated, not arbitrarily censored.
- **Residual / limit — Stronger than unregulated cloud:** Every upload is stake-bonded, traceable to a signed incident, and subject to arbitration review with on-chain consequence. Rebuts the state-level objection that BCAEN could shelter illegal content — it censors such content more effectively than conventional storage.

<a id="s7"></a>

### 7. ECONOMIC & MARKET ATTACKS — Insurer fraud, sponsorship cascade, protocol fork manipulation, fee-market gaming

<a id="c7.1-4-insurer-over-commitment-fraud"></a>

#### C7.1 · §4 — Insurer over-commitment fraud

- **Attack:** Insurer offers insured buffers exceeding their actual pool depth, banking on low simultaneous-incident probability. Cascade failure on correlated events.
- **Primary defence — Real-time encumbrance over gossip:** Insurer UTXO encumbrance tracked and propagated on every covered alert, in total and by parent cell, so concentration of a layer’s clients in one area is visible as well as its overall actuarial leverage. Callers and responders can verify the insurer’s live reserve ratio. Over-commitment is publicly visible.
- **Secondary defence — Market reputation + actuarial science:** Insurers competing for subscribers are rated on their live reserve and historical payout record. Uncorrelated local incidents make actuarial estimates sound when honestly computed.
- **Residual / limit — Correlated disaster scenarios:** Large-scale emergency (riot, disaster) breaks the uncorrelated assumption. Insurer buffer is seized first in order — damaged parties still receive direct caller stake. Loss ceiling bounded.

<a id="c7.2-12-sponsorship-cascade-exploit"></a>

#### C7.2 · §12 — Sponsorship cascade exploit

- **Attack:** Bad actor builds clean stake history, then sponsors many malicious invitees simultaneously to extract value before cascade revocation catches up.
- **Primary defence — Simultaneous cascade revocation:** On any misuse ruling for a covered invitee, the covering stake is claimed AND all dependents lose coverage simultaneously. Sponsor loses capital; dependents lose access immediately.
- **Residual / limit — Pre-ruling extraction window:** Sponsor may extract some value before first ruling lands. Vetting incentive is strong: sponsors price their risk and only extend coverage to invitees they trust.

<a id="c7.3-15-malicious-protocol-fork"></a>

#### C7.3 · §15 — Malicious protocol fork

- **Attack:** Attacker promotes a fork with rule changes that weaken the Sybil defences, reduce bond penalties, or redirect forfeitures.
- **Primary defence — Weighted gossip fork signalling:** Participants signal version preference in metadata on the protocol transactions they already make, weighted by bond and labor ([§15](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s15)). Both forks run simultaneously during transition. Market resolves which fork survives. On-chain bonds do not split.
- **Residual / limit — Positive-sum coordination:** Bitaid forks are coordination disagreements, not monetary contests. Economic layer persists on Bitcoin regardless of application fork outcome.

<a id="c7.4-10.6-10.7-fee-market-queue-manipulation"></a>

#### C7.4 · §10.6, §10.7 — Fee market queue manipulation

- **Attack:** Attacker manufactures dispute queue utilisation to force per-case fee up or down, pricing out honest arbitrators or suppressing fees unfairly.
- **Primary defence — Exponential fee burn + merit-gated slots:** Backlog-driven fee: up to +2.5% every 18 blocks while the funded backlog exceeds a day of capacity, about 4× in a week. Price-out moves underfunded cases to standby, where they add no pressure. Slashed bonds repay the harmed, then pay honest arbitrators’ fees and the case’s evidence retention.
- **Secondary defence — Slot opening requires earned history:** 1,008-block trigger fires only after price-out proves genuine funded demand. New accounts with zero labor score can enter only by winning a Track A competition — fee, bond and exam per applicant — since Track B needs an invitation from a 50-case/90% arbitrator; Track C is dormant under the planned launch.
- **Residual / limit — Three parallel cost channels ([§2.2](https://bitaid-whitepaper.pages.dev/ai/bitaid_v6_specification.md#s2-2)):** Fee escalation + per-node stake thresholds + bond seizure pipeline. Attacker faces three simultaneous capital drains; honest participant with labor history faces only the fee escalation. Channels are independent.

<a id="s8"></a>

### 8. STATE & INSTITUTIONAL ATTACKS — Seizure, subpoena, nation-state verdict corruption — residual risks explicitly noted

<a id="c8.1-14.3-on-chain-bond-seizure"></a>

#### C8.1 · §14.3 — On-chain bond seizure

- **Attack:** State actor compels participant to surrender private keys under legal order or physical coercion.
- **Primary defence — Key custody outside Core daemon:** Keys held by user device, never by Core. Compromised Core cannot redirect funds. Multisig recovery, hardware wallets, and dead-man switches are user choices.
- **Residual / limit — RESIDUAL RISK:** Physical device seizure with key compromise succeeds. Protocol cannot resist physical coercion of the person. This is a human-rights limit, not a bug.

<a id="c8.2-7-14.1-infrastructure-subpoena"></a>

#### C8.2 · §7, §14.1 — Infrastructure subpoena

- **Attack:** State demands logs, participant data, or alert metadata from a central server or service operator.
- **Primary defence — No central infrastructure:** Protocol maintains no server, no database, no log store. All state distributed across participant nodes. IP obscured by Tor. Nothing to subpoena.
- **Residual / limit — Individual node subpoena possible:** A specific archival node could be ordered to produce its slice. BCAEN consent-required access (C6.4) and on-chain audit of access events apply.

<a id="c8.3-10.2-10.9-nation-state-verdict-corruption"></a>

#### C8.3 · §10.2, §10.9 — Nation-state verdict corruption

- **Attack:** State actor with vast resources attempts to corrupt arbitration verdicts on politically sensitive disputes through capital flood, identity infrastructure, or coercion of identified arbitrators.
- **Primary defence — Capture across independent scarce resources:** A majority of the pool must be won seat by seat against honest applicants on live cases, through demand that only seasoned, bonded responders in real cells can generate; every fabricated case stays open to review, and one confirmed fake voids the seats its demand opened. A single panel is re-rolled to ever larger ones, and the staged review overturns it.
- **Secondary defence — BCAEN evidence survives:** Content-addressed evidence distributed before suppression is possible remains the documentary record regardless of which verdict forum resolves the dispute.
- **Residual / limit — RESIDUAL RISK:** A state can coerce identified people; pseudonymity over Tor makes identification costly, not impossible. A state that held every requirement at once for long enough could capture the pool. Its power would then be the oracle’s bounded authority — choosing among pre-signed payouts, never moving funds alone — exercised in public, and answered by a fork.

<a id="s9"></a>

### 9. THE GAUNTLET — Sequential Attack Simulation — Step-by-step: what an attacker must survive to place one corrupted arbitrator in the pool

<a id="attacker-wants-one-pool-slot"></a>

#### 1. Attacker wants one pool slot

The pool is closed. Slots only open on natural turnover, a week of backlog above target, or the small yearly fresh-entry opening, all of them won by competition.

- **TRAP: Closed pool with demand-signalled entry:** Capital alone cannot open a slot. Demand signal required.

<a id="must-create-queue-pressure-432-blocks"></a>

#### 2. Must create queue pressure — 1,008 blocks

Queue depth is weighted by aggregate responder legitimacy and stake. Low-labor cases do not count. The queue clears as arbitrators pick up cases. Keeping the backlog above a day of the pool’s capacity requires dozens of fake high-labor responders, each 90-day seasoned, all in the same cell.

- **TRAP: Queue weight by responder legitimacy:** One fake responder is not enough. Need a pipeline of seasoned fakes generating cases faster than arbitrators resolve them — all with real capital at risk, all cell-scoped, all under honest observation. For one slot.

<a id="must-build-cell-scoped-labor-in-real-cells"></a>

#### 3. Must build cell-scoped labor — in real cells

Labor score is recorded per H3 cell and does not transfer. Remote reputation farming is impossible.

- **TRAP: Cell-scoped labor:** Must operate under honest participants’ continuous observation.

<a id="must-maintain-deception-for-90-days"></a>

#### 4. Must maintain deception for 90+ days

Every fake incident is permanent BCAEN evidence. Retroactive review at 40% dissent catches any slip.

- **TRAP: Temporal seasoning + retroactive review:** 90-day minimum. Every case a permanent, growing liability.

<a id="queue-triggers-slot-open"></a>

#### 5. Queue triggers slot open

Attacker enters coherence competition: must pay participation fee + intention bond + score well on 15 cases (10 live, 5 canon).

- **TRAP: Coherence competition:** Work determines selection, not capital. Must outscore honest applicants.

<a id="wins-slot-enters-30-case-probation"></a>

#### 6. Wins slot — enters 30-case probation

Votes recorded but do not count toward calibration. Seats capped at 1/3 of any panel — cannot control a verdict. 40% dissent on an old case flags for review by the staged review.

- **TRAP: Probation with retroactive exposure:** 40% flags; the staged review confirms fraud at 80% of scheduled seats with at least 24 matching fault votes. Apply §12 separately to each confirmed case.

<a id="survives-1-of-200-arbitrators"></a>

#### 7. Survives = 1 of ~200 arbitrators

Attacker now holds 1/n of the pool, where n grows over time. To corrupt a majority, repeat steps 1-6 (n/2+1) times.

- **RESULT: Compounding traps, not independent filters:** Each “success” increases exposure. The defence accelerates.

Bitaid — Threat Vector Map · 38 vectors across 9 categories · Each defence layer closes a gap the previous layer left open. Each layer penetrated forces the attacker to maintain a larger, longer, more visible deception. Fee compounding is the gravitational sink — by week 4 the time trigger alone has multiplied the fee about 790,000× in fees. Residual risks noted explicitly. Nation-state attackers face the same multi-dimensional barrier as anyone; formal arbitration is a commercial option, not a defence. Protocol is not a magic box. Specification v6.0 · 2026
