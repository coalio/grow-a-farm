# COA-9 · Desktop measurements for the one-field wheat loop

**Done** · [Task index](../README.md)

Parent: [COA-3](../wheat-loop-verification/summary.md)

On `develop`: [PR #9](https://github.com/coalio/grow-a-farm/pull/9) · [63c8b7c5](https://github.com/coalio/grow-a-farm/commit/63c8b7c5bb7a7fcd9a2dcca4468d682618cce585).

Separate GitHub branch: [wip/coa-9-resource-sampler](https://github.com/coalio/grow-a-farm/tree/wip/coa-9-resource-sampler) · [9ded0772](https://github.com/coalio/grow-a-farm/commit/9ded0772cf19a5bbac3e12c3798934c3e7e7f795).

## Objective and scope

Measure the implemented one-field desktop loop without treating delivered callbacks as displayed frames.

## Decisions and verified results

The accepted 0415 sampler passed bundle, lifecycle, route, export and analyzer replay. The recorded 37 measured laps delivered 55,380 PreRender intervals; p95 was 17.8391 ms. Useful first control and hardware performance are unscored.

## Files and evidence

[Branch and resume point](artifacts/checkpoint.md) · [observations](artifacts/observations.md) · [Evidence inventory](artifacts/README.md)

## Limits and next action

The later resource collector is branch-only. Its independent review passed but final parent acceptance was not observed. Do not activate it or substitute its data for the reference.

---

## Historical implementation notes

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Objective and boundary

COA-9 slice 0101-0040 adds an operator-only route capture and offline verification for one player on the default Crops wheat field. The native worktree is Ubuntu 22.04, branch `test/one-field-baseline`, at `a8e44170a113209b171bf9a671cce4633a3fd189`. The 41 inherited dirty paths and the 28 entries from the COA-6 approved-input manifest all match their original hashes. No production source, mapping, inherited patch, workflow, dependency or repository metadata changed.

## Implementation

- `tests/studio/sample.luau` owns one client PreRender connection with a preallocated 20-byte record per callback for raw seconds, independent local clock offset and engine frame ID. It stores sparse markers and stops on overflow, timeout, cancellation, error or normal completion. The buffer prefix remains available for diagnostics after disconnection.
- `tests/studio/route.luau` drives the west approach, harvest settle, off-pad pause, deposit settle, pad hold, return and observed regrowth. It captures position, observed readiness and numeric owner stock anchors. The sustained windows round 180 s and 900 s up to the first complete lap. The short controls round 45 s up the same way.
- `tests/studio/baseline.client.luau` and `bundle.mjs` deliver a self-contained LocalScript for a disposable Studio copy. Client-local bindables own start, abort, post-capture export and discard. The script checks the one-player scene and camera/viewport at route anchors. `export.luau` frames the ordered trace with per-record SHA-256, run identity and end counts. `analyze.mjs` validates the trace and computes nearest-rank run, phase, active/waiting and early/late statistics off-engine. It reports invalid data as unmeasured with diagnostic context.
- `test-sample.luau`, `test-route.luau`, `test-analyze.mjs`, `check-bundle.luau` and the 742.125 ms synthetic interval fixture exercise this same capture, route, export and analyzer. `tests/check-place.luau` checks for the instrumentation by object name and script source. `tests/README.md` and `tests/studio/BASELINE.md` give the delivery, control, abort, export and follow-up protocol. The existing correctness snippets remain separate.

## Verification and resolutions

The initial behavior check ran the existing sampler with deterministic mocked engine signals. It exited 1 because it observed zero PreRender subscriptions and one Heartbeat subscription. The [initial RED](artifacts/initial-red.txt) preserves the assertion. Replacing the idle sampler with a bounded capture and disconnect passed the same single-stream/ordered-interval intent. The lifecycle check exposed the missing marker handling. Marker overflow now stops the observer, and the test drives it through the protected route body because overflow interrupts that body. The analyzer check first rejected the valid synthetic trace because route validation was absent. After implementing it, a waypoint mutation showed that phase labels alone did not establish the path. Position anchors and offline waypoint checks resolved it. All of these checks are green in the [validation record](artifacts/validation.md).

The final default build and its raw input both have SHA-256 `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`. The build emitted a fresh `no_candidates` apply report with all six validation checks passing. The report's revision, manifest, catalog, raw and final sizes and hashes were independently verified. Source-map inspection covered 66 mapped paths. The serialized-place test checks both production entry points and test isolation.

## Performance and follow-up

The shipped place is byte-identical, so this change has no shipped runtime cost. In a disposable test client, the observer has one callback, constant work and no per-frame table allocation. The sustained raw buffer is capped at 5.76 MB plus up to 1,024 anchors. Stock, position and soil observations are sparse and outside PreRender. Formatting, hashing and sorting run after disconnection. A live histogram could reduce observer memory but would lose ordered intervals and independent clock/frame auditability. External MicroProfiler captures are useful for establishing observer cost and investigating stalls, with a separate collection workflow and engine overhead. Use matched short on/off controls before trusting a sustained baseline on a budget phone or tablet.

Studio delivery and export were compiled offline. Roblox signal cadence, engine FrameNumber/clock agreement, live log transport, player motion, and device overhead are unverified. The reproducible synthetic sustained run covered 8 warm-up and 39 measured laps. Its times and injected long interval are test inputs, with zero live performance claims. The operator protocol specifies exact steps for the short controls, sustained Studio route, P1/T1/C1, external join timing, real touch, memory, draw/geometry, server CPU, network, thermals and intended load. These remain unmeasured. The mandatory native Stop review must evaluate the exact current delta before completion.

## COA-9 repair 0101-0300

### Operating evidence and reproduction

The independent short ON run used an ordinary StarterPlayerScripts LocalScript in Studio 0.751.0.7511608 after a ready join. At 2027-01-01T08:42:18.710Z the run `[trial identifier omitted]` hit “The current thread cannot read 'FrameNumber' (lacking capability InternalTest)” in `OneFieldBaseline:282` from line 365 (`baseline.client.luau:70`, with another access at line 76). It ended `error` before the collector existed. A subsequent Export reported that it needed a finished capture and emitted zero records. The external verifier exited 1 with `unmeasured`, reason `missing end record`. The prior matched OFF route completed two laps. A cancelled OFF was rejected. The two authorized operator evidence files were read and their digests recorded below. No Studio rerun was performed.

At this increment's SessionStart, the same branch and HEAD had 58 approved dirty files, including 41 frozen COA-4 through COA-6 inputs. Before repairing, the real old short ON bundle was generated and loaded under Lune with ordinary-client engine boundaries. Its public Start event reached the same generated line 282 and failed before subscribing. The exact RED command, output and exit 1 are preserved in the [repair RED](artifacts/repair-0101-0300-initial-red.txt) and [validation record](artifacts/repair-0101-0300-validation.md). The existing collector evidence predates this increment and remains in place.

### Implementation and limits

- The LocalScript creates a run identity and lightweight capture before checking the scene/graphics and attaching observers. The protected startup and route own both observer registrations and the movement request. Callback errors are caught on their own execution paths. Start, Abort, Export and Discard distinguish a finished error or cancellation from a partial or missing export. Observer and movement cleanup are bounded, retry an initial cleanup fault, and keep failures visible. A new Play session is required for each run, including retries, to preserve the initial stock and position. The absolute minimum for export remains a run identity, a clock, and working local JSON/hash/output APIs.
- The primary `PreRender` stream and independently delivered `BindToRenderStep` witness carry engine-supplied delta seconds and timestamps from the same local monotonic `os.clock()` origin. The analyzer requires matching counts and plausible one-to-one pairing across the whole interval, including its edges. Neither stream assigns engine frame IDs. The previous protected frame-ID invariant cannot be evaluated by an ordinary client. Version 2 therefore retains clock, coverage, route, provenance and checksum gates and refuses qualified frame scores even when both streams agree. Delayed dispatch or a phase mismatch can reject a trace. Common-mode loss can be indistinguishable from a stall. The long interval is preserved when both deliveries and clock evidence support it. OFF installs neither callback and allocates neither buffer. Its comparison requires the same independent tool on both runs.
- The collector and tests remain under `tests/`. A second protocol signature is included in the reopened-place exclusion check. The guide covers the actual west approach, cut and 0.8 s settle, off-pad pause, transfer and hold, return and readiness-confirmed regrowth. Its observed revision and amount anchors come from the ordinary owner projection in `src/server/network/farm-projection.ts`. The 10 Hz server sample and 20 s per-cell regrowth are implemented in `farm-session.ts` and `crop-field.ts`. The observer makes no additional network request and infers neither authoritative credit nor missing events from coalesced stock.
- The default place has no sampler cost. In a disposable ON client, the two callbacks each do constant work and fixed writes, with no per-delivery tables, formatting, replication or polling. Raw capacity is 0.672 MB short and 8.064 MB sustained, plus at most 1,024 sparse route markers. An online counter or histogram would cost less memory but could not independently diagnose boundary loss, skew or individual long intervals. An engine or presentation trace with full-window coverage would give stronger independence, with its own capture overhead and synchronization requirements. Compare matched short ON and OFF on a cooled host and on budget phone/tablet hardware before interpreting sustained comparisons. Clock thresholds and CPU, allocation and output behavior remain unverified in live Studio.
- The smallest next operator test is an ordinary short ON completion and separate Abort run in disposable one-player Play, each with its own export. The next evidence for frame qualification is an independently timed, loss-accounted frame trace spanning the claimed window and aligned with the route markers. A short matched profiler pair can check dispatch, spike alignment and the cost of the observer. It cannot establish sustained P1 thresholds. Cold/warm/reconnect to usable, the physical P1/T1/C1 runs, real touch, sustained p95/p99, memory, render geometry/draws, server CPU, traffic/network, thermals, observer overhead and intended load remain unmeasured.

### Validation and review

The [repair validation record](artifacts/repair-0101-0300-validation.md) lists commands, expected negative exits, evidence digests and scope comparisons. Offline validation passed for the short and sustained routes, matched OFF identity, generated-bundle startup and teardown, deterministic exports and verifier integration. The two-stream observer detects engineered one-sided losses at startup, within the route and at shutdown. The synthetic full-overlap loss with a coalesced delta and the preserved 742.125 ms stall produce byte-identical public records. Both remain diagnostic. The default place, provenance and serialized exclusion tests passed. No staging, commits, deployment or production edits were made. This record precedes the required fresh native Stop review of the exact session delta.

## COA-9 export 0101-0415

### Evidence and scope

Native Ubuntu 22.04 WSL, `test/one-field-baseline`, HEAD `a8e44170a113209b171bf9a671cce4633a3fd189`. SessionStart captured 61 approved dirty files, including the 41 frozen COA-4 through COA-6 inputs. Input pins supplied by the controller were 0300 review `b275d2b5196cde9f1ec3704a293ef02fa70189caeb9e5ac1f21d8e11d888b347`, cumulative task `416b266a40eec5e09692a35c92471c4d3f167e09c1f69a47f0a896f5e39cbc2e`, and combined `d94753706c09eccddbaade2f52231d482dc69f362c836cc56ed47e128c109cba`. The old place and bundle source pins were reproduced locally before edits. The 0300 command ledger has 86 lines. Its historical validation note says 95 and is retained as written.

Both private 0350 short ON disk exports completed receipt and numbered ordering with 274 records each, 22 intact anchors and 2,990 declared rows per stream. Both had 248 checksum errors, first at sequence 24. Each bad record was 1,022 disk bytes excluding newline, with 124 RENDER and 124 WITNESS failures. For sequence 256, the disk message matched the first 952 of 1,085 bytes from the retained Output tail after a 70-byte disk prefix. Both original disk files were read in place, independently hashed and rejected by both analyzers. No 0350 raw files were imported. The old cancellation export proved explicit cancellation after 0.301 s. Its first position read came 0.85 s after the abort request returned and the avatar later stayed near X=-17.6. The 0350 evidence leaves motion at the abort and its engine cause unresolved.

### Implementation and verification

- `tests/studio/export.luau` emits version 3 with a 896-byte whole-message budget, length-aware timing chunks, UTF-8-safe checksummed header continuations, original numeric formats, exact stream offsets and END counts. `analyze.mjs` bounds and verifies the complete attempt, retains legacy V2 rejection, and keeps the paired-stream timing, coverage and route gates.
- The test-only stop path disconnects and immediately replaces the original mover's point goal with its current position and independently clears directional input. Each operation is attempted if the other fails, and a transient release failure is retried and exported as an error. Mocked mid-leg Abort, callback error, either release failure and destruction cover pending point motion, queued deliveries and bounded updates after stopping. `abort-proof.client.luau` gives the operator a separate bounded Heartbeat trace and synchronous handler snapshots. The proof records point goal, velocity, position, latency and subsequent motion. Completed controls run without it.
- The [0415 validation note](artifacts/export-0101-0415-validation.md) records exact pins, byte ceilings, negative evidence and validation results. Generated command receipts and fixtures are private in ignored `dist/export-0101-0415/`. The fresh default artifact remains byte-identical to the pinned 108,028-byte place. The source map and reopened place exclude the harness, probe and tests.
- The shipped runtime has no sampler cost. This increment adds post-capture parsing and more lines to a disposable test export. The ON callbacks retain fixed work, two buffers totaling 0.672 MB short or 8.064 MB sustained, and sparse anchors. OFF has no buffers or observer callbacks. Export formats at most 24 rows per chunk and reuses its row table. Each line is independently hashed and the output yields per 32 records. Offline short and sustained cases delivered 435 and 7,345 records under the modeled disk sink. At capacity the worst physical byte ceiling is 4,338,688 short and 40,383,488 sustained, including conservative prefix and line-ending allowance. Studio retention, export wall time and observer cost on budget phones and tablets require live controls. A packed binary/base64 transport would reduce line count and log pressure at the cost of a new codec and harder inspection. A histogram would reduce storage but lose ordered callbacks, continuity checks and sparse boundaries.
- Next authorized operator action is a fresh short ON/OFF pair and a separate mid-leg cancellation trial from the [guide](../../tests/studio/BASELINE.md), using contiguous disk ranges, exact pins and receipt reconciliation. Real Studio delivery of this candidate, physical motion and device or sustained performance remain unmeasured. Diagnostics continue to distinguish recorded public callbacks from full frame coverage. The native Stop gate owns independent review of this candidate's exact session delta.
