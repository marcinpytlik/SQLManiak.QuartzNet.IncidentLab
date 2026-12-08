# Phase 00.1 — Incident Reconstruction & Evidence Classification

Date: 2026-12-08. Status: DRAFT — awaiting review. No experiments executed.

## 1. Purpose and boundaries

Reconstruct the reported application connectivity incident as a testable, anonymized model. Do not equate the lab with production or infer root cause from a query name. Production records remain outside this public repository.

## 2. Evidence register

Classification: O = reported observation; X = reported exclusion (limited to reviewed sources); U = unknown; H = hypothesis. All production observations below are transcribed from the prior analysis, not independently revalidated against raw logs in this phase.

| ID | Class | Finding | Source type | Limitation |
|---|---|---|---|---|
| E01 | O | Application reported database connection failures during an approximately 15-minute window | Application incident report | Exact exception stage, error number and client timestamps unavailable |
| E02 | X | SQL Engine restart was excluded in prior analysis | Server diagnostics | Preserve uptime and error log evidence privately |
| E03 | X | FCI failover was excluded in prior analysis | Cluster diagnostics | Does not exclude transient network or resource faults |
| E04 | O | Established TCP connections and a listener were observed | TCP state snapshot | Snapshot does not establish connectivity for affected clients throughout the incident |
| E05 | O | SQL user connection samples remained substantial | Monitoring snapshots | Aggregation hides short-lived changes; sessions are not equivalent to sockets |
| E06 | O | Blocked tasks were observed | SQL monitoring | Blocker chain and affected resources not established |
| E07 | O | Scheduler-state table query identified | Query text/hash investigation | Attribution to Quartz.NET, timing and causal role unconfirmed |
| E08 | O | Selected TCP/IP and firewall events were not found | Windows event log review | Absence of events is not absence of network faults; audit coverage unknown |
| E09 | O | Cumulative batch counter was available | SQL monitoring | Not instantaneous requests/sec; calculate deltas with elapsed time and reset checks |
| E10 | U | THREADPOOL evidence unavailable | Monitoring gap | Neither confirmed nor excluded |

## 3. Relative timeline

T0 = reported beginning of incident; T+15 min = reported end. These are relative, approximate markers, not reconstructed packet-level timestamps.

| Interval | Known | Unknown |
|---|---|---|
| Before T0 | Monitoring baseline samples available | Exact workload, scheduler cadence and client connection health |
| T0 through T+15 min | Application connectivity errors reported | First failure, ordering of blocking and retries, affected client scope |
| After T+15 min | Reported incident window ended | Exact recovery trigger, backlog and recovery latency |

Do not place snapshots within this timeline until original timestamps and timezone are verified. Preserve original timestamp and UTC conversion, clock offsets and sampling intervals privately.

## 4. Competing causal models

| ID | Candidate mechanism | Distinguishing evidence | Alternative explanation |
|---|---|---|---|
| M01 | Client-to-SQL network interruption | Failed proxied probes while direct independent probes succeed; transport errors | Authentication or client resource pressure |
| M02 | SQL blocking | Requests reach SQL, lock waits and blocker chain precede scheduler failure | Network failure leaves open transactions |
| M03 | Client pool exhaustion | Pool acquisition timeout, active leases, pending opens; direct probe remains healthy | Pool pressure secondary to slow SQL |
| M04 | SQL worker exhaustion | THREADPOOL waits, worker occupancy and independent SQL probe degradation | CPU, IO or other resource bottleneck |
| M05 | Scheduler coordination failure | Delayed check-ins, lock waits, misfires or recovery correlated with fault | Scheduler affected by shared dependency |
| M06 | Authentication/pre-login failure | Stage-specific provider exceptions and handshake diagnostics | Network timeout during handshake |

Multiple mechanisms may coexist. A successful direct probe only demonstrates health of that path and operation at its timestamp.

## 5. Hypothesis traceability

| Hypothesis | Scenarios | Support criterion | Counterevidence |
|---|---|---|---|
| H01 | T07–T10, T14 | Client path fails repeatedly while independent SQL probe succeeds and uptime unchanged | Both paths fail, or restart detected |
| H02 | T08–T11 | Network fault precedes rising leased connections and pool wait/failure versus baseline | Pool stable or exhaustion precedes fault |
| H03 | T03–T06 | Verified lock chain on target resource precedes delayed scheduler operations while independent SQL probe succeeds | No lock chain or no scheduler impact |
| H04 | T09–T10, T16–T17 | Measured retry rate and workload exceed matched no-fault baseline after restoration | No meaningful increase or increase explained by workload change |
| H05 | T01–T05, T16 | Scheduler-state query observed normally and/or affected after independently injected fault | Evidence shows query itself initiates blocking or resource pressure |

These criteria support or weaken lab hypotheses; they do not prove the production root cause. Numeric thresholds, repetition counts and timeouts must be fixed before fault runs in subsequent phases.

## 6. Identify actual scheduler technology

Obtain authorized application inventory: runtime (Java/.NET), package/version or deployment manifest, scheduler configuration, data provider, schema version, table prefix, scheduler/instance names, clustering, check-in interval, retry and misfire settings, connection string settings without credentials, workload and concurrency. Compare captured SQL including predicates and parameter types to source code at the matching release/tag. A table prefix or SELECT text alone does not establish implementation.

## 7. Evidence acquisition plan

| Layer | Collect | Resolution / qualification |
|---|---|---|
| Application | Full exception chain, provider error number, stage, attempt ID, UTC time | Distinguish DNS, TCP, pre-login, login, pool acquisition and command execution when instrumentation permits |
| SQL | Uptime, error log, XE, sessions, requests, waits, blocking, worker usage | Capture short-interval deltas; record XE loss and collection permissions |
| Network | Independent probes from affected client and alternate path, TCP counters, authorized traces | Separate endpoint, intermediary and proxy behavior |
| Cluster | Resource owner changes, cluster events | Control evidence; single SQL container cannot reproduce WSFC behavior |
| Quartz | Instance identity, actual SQL, check-ins, misfires, job recovery | Version-specific behavior; compare against source |
| Clock | UTC timestamp, monotonic duration, offset | Correlate with uncertainty bounds |

## 8. Lab evidence contract

Every run records RunId, ScenarioId, UTC start/end, monotonic durations, topology, git commit, image digests, package versions, settings (redacted), seed, baseline, injection, restoration, cleanup, raw evidence references and result classification (PASS/FAIL/INCONCLUSIVE). Log collector failures explicitly. An evidence manifest contains relative artifact paths and SHA-256 checksums. Do not commit credentials, production identifiers, raw production logs or packet payloads.

## 9. Experimental safeguards

Use only synthetic jobs and an isolated Docker lab. No production endpoints or credentials. Direct diagnostics bypass fault injection; a separate client-like probe follows the faulted path. Add bounded run duration, cleanup and restoration verification. Use explicit container and database allowlists. No FCI equivalence claim. A Toxiproxy fault is a stream-level model rather than proof of a physical network fault.

## 10. Acceptance and handoff

- [x] Anonymized evidence register and relative timeline drafted.
- [x] Alternative causal models and hypothesis-to-test mapping drafted.
- [x] Evidence gaps and acquisition requirements documented.
- [x] Public repository privacy boundaries recorded.
- [ ] Review against original incident records privately.
- [ ] Confirm classification and approve unresolved gaps.
- [ ] Approve Phase 00.1 closure.

Next: Phase 00.2 — Experiment Design & Measurement Contract (controls, numeric thresholds, repetitions, fault/recovery criteria). No implementation or production diagnosis approved by this draft.
