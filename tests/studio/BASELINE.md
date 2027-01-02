# One-field baseline

## Set up a disposable Studio copy

1. Build and test the default place with the [repository commands](../README.md). Record the source revision, build report, validated place SHA-256, Studio/Roblox version, host or device and OS, graphics level, viewport/orientation, camera, input method, network, power mode and initial thermal conditions. Use the unchanged default Crops field (12×12 wheat), one player and identical settings for every comparison. Record unexpected input, backgrounding, resize, reset, connection loss, and any tool attached during collection.
2. Generate a self-contained LocalScript for each control and the sustained profile. Save the two hashes printed by each build with the run notes. The place and source hashes should agree across all three variants.

   ```sh
   RUN_DIR=dist/export-0101-0415/operator
   mkdir -p "$RUN_DIR"
   for variant in short-on short-off sustained-on; do
     node tests/studio/bundle.mjs dist/grow-a-farm.rbxl "${variant%-*}" "${variant##*-}" \
       > "$RUN_DIR/$variant.client.luau"
     lune run tests/studio/check-bundle.luau "$RUN_DIR/$variant.client.luau"
     sha256sum "$RUN_DIR/$variant.client.luau"
   done
   ```

3. Open a disposable copy of that exact place in Studio Edit, with Rojo sync off. Insert a LocalScript called `OneFieldBaseline` in **StarterPlayer > StarterPlayerScripts** and replace its entire contents with the generated file. Keep the default place artifact intact. Each build of the bundle embeds the hash of the input place file and the four instrumentation sources. Verify the copied file and record the hashes yourself since the client cannot attest which place was opened.
4. Start one-player Play. Switch to the **Client** Command Bar and run [join](join.client.luau) at spawn. Confirm normal camera, normal motion settings, usable controls, empty owner stock and populated field. Run harvest, deposit, remount and other correctness snippets in separate sessions so their movement and observers cannot overlap this run.
5. In the Client Command Bar, fire Start once and then leave controls and viewport alone until completion. A fresh Play session is required for each run or retry. Watch the session's `State` and `RunId` attributes in the client Explorer. Use the existing Client context for these commands.

   ```lua
   game.Players.LocalPlayer.PlayerScripts.OneFieldBaselineSession.Start:Fire()
   ```

## Route and windows

Each automated lap walks west from spawn through the gate at **X=-18, Z=0**, then to soil center **(-36, 0)**. Movement triggers the normal server harvest. Observe the swing and cut while approaching and at the center. Capture the center arrival and **0.8 s** settle, then exit to **(-13.5, 0)** and remain off-pad for **0.5 s**. Walk onto Delivery **(-13.5, 9)**, capture transfer during entry and the **1 s** settle, then hold another **1 s**. The owner projection must show a loaded harvest, unchanged stored stock off-pad, an observed deposit with a larger stored total and zero carried, and the same observed revision/counts through the hold and return. Return via **(-13.5, 0)** to spawn. Keep the same input and camera in all repetitions.

Wheat regrows 20 s after each cut. The route conservatively waits at least 20 s from the deposit approach anchor and checks the current replicated soil for no remaining `Cut0`–`Cut143` flags before starting another lap. A preceding loaded lap must have shown some cut flags. A readiness observation has replication limits, and elapsed time alone never authorizes the next lap. Missing readiness, unexpected stock, character changes, layout drift or a waypoint timeout ends the run as unmeasured. The sparse stock anchors contain revision, carried and stored amounts and last observed action. These numeric totals can exceed the 18 visible bundle cap. A revision jump identifies unsampled revisions. Record missing anchors and these gaps explicitly. The owner projection can coalesce updates, so anchor differences establish neither exact yield nor authoritative or intervening credits.

- `sustained on` starts collecting render callbacks before the first warm-up lap. Warm-up reaches at least **180 s**, measured reaches at least **900 s**, and each window ends at the first complete lap boundary at or after its target. Record both actual durations, including the tail lap overrun. Timing at the start of approach can include initial harvest effects when crossing the gate. Transfer may begin during pad approach.
- The offline diagnostic pools delivered callbacks in each window, with per-phase p50/p95/p99 in milliseconds using rank `ceil(p × n)` and also the maximum. It includes early and late complete laps wholly inside the first and final thirds of the actual measured window. Laps crossing a third boundary contribute to the full measured window only. Off-pad pause, pad hold and regrowth are waiting. Harvest and deposit settle are active. Inspect the active, waiting and phase results alongside the mixed total.
- Samples belong to the phase of their endpoint (the last delivered callback at each anchor defines the boundary). A boundary-crossing interval can include time from both phases and is retained once. The first callback lacks an in-capture predecessor. It stays in the export and is excluded from percentile and coverage calculations. Pre-route and post-route edges stay in the raw export with their elapsed time. No separate snippets are joined into the trace.

## Abort, export and recompute

If settings or input changed, fire `Abort` in the Client Command Bar. The stop path disconnects the observer, replaces the point goal with the current root position, and clears directional input from the harness. Wait for terminal `State` and check `Detail` before exporting. Use `Export` after success, abort or error. A setup failure can leave zero frames. Force-stopping Play loses an unexported capture.

```lua
game.Players.LocalPlayer.PlayerScripts.OneFieldBaselineSession.Abort:Fire()
game.Players.LocalPlayer.PlayerScripts.OneFieldBaselineSession.Export:Fire()
```

Run the commands separately. For a completed control, invoke Export only. Record a byte offset or line number in the owned client disk log just before Export. Wait for `ExportState=complete` and the matching “Baseline export finished” receipt. Save the entire byte-preserved range for that attempt, from the recorded boundary through the receipt, including Studio prefixes and line endings. Record the RunId, range, receipt count, digest, verifier exit, and exporter elapsed time separately from capture timing. Count the raw scoped records and reconcile that count with the receipt and the verifier's parsed rows and markers. A success receipt establishes only that the script finished emitting. The earlier 0350 disk observations retained END despite truncated interior lines.

Use a fresh filename for every attempt. Preserve the first artifact if a retry is needed. Keep rotated segments separately and reject the attempt if the range is missing, clipped, mixed, duplicated or cannot be attributed to one complete invocation. Use the Output panel to locate the run. Its retained history can be shorter than the disk trace.

```sh
# ATTEMPT_LOG is the contiguous disk byte range for this single export.
# PROFILE is short or sustained and MODE is on or off.
sha256sum "$ATTEMPT_LOG"
node tests/studio/analyze.mjs "$ATTEMPT_LOG" "$RUN_ID" "$PLACE_SHA" "$SOURCE_SHA" \
  studio "$PROFILE" "$MODE" > "$ATTEMPT_LOG.json"
```

The `FARMBENCH3` envelope caps the whole emitted message at 896 bytes, including RunId, sequence, checksum, kind and offsets. It allows 124 bytes for a log prefix plus two bytes for CRLF within 1,022 bytes. This is a conservative engineering model based on the observed 70-byte prefix and 1,022-byte disk clipping. Actual Studio output limits and retention can vary. Escaped UTF-8 metadata can continue in `META` lines before the first anchor. Timing chunks fit by encoded bytes and have up to 24 rows. The analyzer verifies the sequence and checksum of each entry, chunk offsets, footer counts and provenance. With the largest supported capture and ID, each nonfinal timing chunk fits at least 15 rows at worst numeric widths. Including 1,024 anchors, up to 12 header lines and END, the conservative limit is 39,437 records and 40,383,488 physical bytes at 1,024 bytes per record. Short has the corresponding ceiling of 4,237 records and 4,338,688 bytes. The analyzer rejects files over 40 MiB. Keep unrelated log volume out of the attempt window to leave room under that cap. Export yields after each 32 records. At the sustained ceiling it can yield up to 1,232 times before the receipt. Record wall time and disk retention separately, first with short controls and then for any authorized longer collection.

### Separate mid-leg cancellation proof

Complete ON and OFF controls without the probe. For a separate fresh short ON Play, run [join](join.client.luau) and then the entire [abort proof](abort-proof.client.luau) in the Client Command Bar. Keep the client focused, and leave player input alone. The snippet starts the route, waits at most 2.5 s for the first gate target with X between -10 and -3 and westward velocity, then requests Abort locally. It records the preceding Heartbeat, dispatch, the actual handler's before/after snapshots and at least 1.25 s of subsequent samples. Each observation has a local clock, position, velocity, point goal and movement direction. The later samples check the old target is gone, the goal stays fixed and movement settles without resuming. Inspect the `BaselineAbortProbe` lines by RunId, including any proof failure. Save that separate disk range before exporting the capture.

Require handler dispatch within 75 ms, before-to-after within 25 ms, and no subsequent observation gap over 75 ms. A late handler or an already stationary/near-gate avatar is an unsuccessful trial. The procedure allows up to 2 studs of transient horizontal displacement and checks speed, directional intent and displacement after 250 ms. These are trial thresholds for a quiet flat first approach. Report the actual timestamps and motion; the immediate snapshot may show residual velocity. This separates settling from continued travel to the original goal and separates handler latency from later observation latency.

After the probe, wait for terminal `State=cancelled`, run Export, and verify the separate complete attempt. Require one `approach` marker, nonempty streams, matching counts and exit 1 with `capture status cancelled`. Preserve failed evidence as such. Exercise `Discard` after each finished export and verify the session folder disappears. Stop Play and check the client is gone before the next run.

`PreRender` and `BindToRenderStep` are public client APIs. The first is the primary stream and the second records a separate delivery independently of the first. Both receive a render delta in seconds and record seconds from the same local monotonic `os.clock()` origin. The bound delta is stored as float32. The verifier requires equal delivery counts from start to stop and monotonic timestamps in both streams. Matching by delivery order also requires equal deltas within float32 rounding and callback clock skew at most 4 ms and below half the nearest neighboring callback spacing in either stream. It checks startup and terminal clock coverage, the local clock gap against each reported delta (4 ms or 20%, whichever is larger), and the total against the covered clock span (50 ms or 1%, whichever is larger). The first delta is excluded from elapsed coverage because its preceding delivery is outside the capture. One-sided lost deliveries can invalidate the trace at either edge or within the stream. A long interval remains in the export and the diagnostic if both deltas and clocks support it. The local clock can expose some shared losses. Shared loss with a coalesced delta can look exactly like a stall, and both APIs run in the same engine render phase.

A valid ON trace returns `result=diagnostic` and `qualification=unmeasured`. Its ranks describe observed callbacks, with ordinal row boundaries at sparse markers. They provide no engine frame identities, score or target verdict. A broken trace, explicit noncompletion or incompatible format returns `unmeasured`, exit 1, and no ranks. A valid OFF control returns `unmeasured` with reason `observer-off control` and exits 0. Exit 0 on either path means the verifier could interpret the artifact. Check reported elapsed and row boundaries against the raw evidence.

## Controls and subsequent device gates

Run matched fresh-join `short on` and `short off` controls to at least 45 s, rounded up to a complete lap. Both use the same route and sparse anchors. OFF registers neither callback and allocates neither timing buffer. Use the **same independent frame timing tool and settings** in both runs. Alternate order on a cooled host. Record independent frame distributions and stall observations, client memory at start, peak and end, and temperature or OS thermal state. Measure export separately after disconnection. The collector reserves 16 bytes per primary row and 12 per witness, with 24,000 rows per stream for short runs (0.672 MB total) and 288,000 per stream for sustained (8.064 MB total). It caps sparse anchors at 1,024. The callbacks do fixed work without per-delivery tables or serialization. Both the time cost and memory/thermal effect on budget phones and tablets require the matched test.

The smallest additional evidence for continuous frame qualification is an independent engine or presentation trace with ordered frame boundaries and coverage/loss information across the claimed window, synchronized to its start/end and route markers. A short engine profiler capture aligned to one ON lap and the matching OFF lap can check pairing behavior, investigate a spike and estimate short observer overhead. A short profiler sample cannot qualify a 900 s window. Extend the independent trace across the sustained measurement window, with bounded recorder overhead and explicit coverage, before scoring that window.

Studio results include engine/editor overhead. Short controls and synthetic tests do not satisfy sustained acceptance. On physical **P1** (budget Android), document device/OS/RAM and use real touch to verify the route, camera framing, gate, marker visibility and thumb reach. Record cold join externally from initiating join until the world and controls are usable (goal **≤15 s**), then time warm join and reconnect separately. Repeat at least three comparable sustained post-warm-up runs where feasible. P1 sustained frame p95 target is **≤33.3 ms**. Investigate **p99 >50 ms** and visible stalls, including early versus late and active versus waiting. Repeat the relevant route and touch/layout checks on **T1** (physical tablet) and compare with **C1** (stronger physical control). Record memory peak and growth, thermal change, culling/streaming, draw calls and triangles, server script/physics CPU and traffic on documented representative and degraded networks. Then repeat with the intended player/plot/entity load using a separately authorized test environment. Keep device, cold/warm/reconnect, real touch, memory, thermal, observer overhead, render cost, CPU, traffic and intended-load acceptance unmeasured until those checks are actually run.

## Reproduce the offline checks

```sh
RUN_DIR=dist/export-0101-0415/offline
mkdir -p "$RUN_DIR"
lune run tests/studio/test-sample.luau
BUNDLES=dist/export-0101-0415/operator
lune run tests/studio/test-bundle.luau "$BUNDLES/short-on.client.luau" on "$RUN_DIR/mock-on"
lune run tests/studio/test-bundle.luau "$BUNDLES/short-off.client.luau" off "$RUN_DIR/mock-off"
lune run tests/studio/test-bundle.luau "$BUNDLES/short-on.client.luau" motion "$RUN_DIR/mock-motion"
for profile in short sustained; do
  lune run tests/studio/test-route.luau "$profile" "$RUN_DIR/$profile.log"
  node tests/studio/test-analyze.mjs "$profile" "$RUN_DIR/$profile.log"
done
lune run tests/studio/test-route.luau short "$RUN_DIR/short-off.log" off
node tests/studio/test-analyze.mjs short "$RUN_DIR/short-off.log" off
```

The synthetic driver exercises the collector, shared route and checked exporter without Studio. It supplies an explicit long interval from the checked-in fixture. The report identifies its source as `synthetic` and leaves qualification unmeasured. Mutations and dropped deliveries cover bad evidence, and a common-mode fixture yields the same public trace as a stall.

Run `test-export.mjs LOG ID PLACE_SHA SOURCE_SHA MODELED_LOG SHORT_OR_SUSTAINED on|off|cancelled|error` on the generated mock records to apply the observed Studio prefix and clipping model. For maximum-width stress, generate `test-export-widths.luau PROFILE LOG` with Lune and pass that log to `test-export.mjs` with an ID of 64 `x` characters, digests of 64 `a` and `b` characters, and scenario `widths`. These fixtures test raw precision and transport limits offline. Use a fresh ignored output directory for each invocation. The privately recorded 0350 failures are separate operator evidence.
