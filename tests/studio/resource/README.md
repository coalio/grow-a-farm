# One-field resource trial

Use a fresh, disposable one-player Studio Play session for this companion. It walks the same [one-field route](../BASELINE.md#route-and-windows) for at least 45 seconds, ending on a complete lap. It records resource samples on both sides. Keep the released timing harness, abort proof, and other observers out of this Play session.

## Assemble and run

From the checkout root, use the pinned Node/Lune tools and the validated production place.

```sh
OUT=dist/stats-0101-0606/operator
mkdir -p "$OUT"
for side in client server; do
  node tests/studio/resource/bundle.mjs dist/grow-a-farm.rbxl "$side" \
    > "$OUT/one-field-resource.$side.luau" 2> "$OUT/$side.identity"
  lune run tests/studio/check-bundle.luau "$OUT/one-field-resource.$side.luau"
done
cmp "$OUT/client.identity" "$OUT/server.identity"
sha256sum dist/grow-a-farm.rbxl dist/place-audit.json "$OUT"/*.luau
```

1. Record the place, report and bundle hashes, the common companion hash from `client.identity`, revision, engine, host/OS, graphics, viewport, input, network and initial thermal conditions. Open a disposable copy of that exact place in Edit with Rojo sync off. Put the generated client source in a LocalScript named `OneFieldResourceClient` under **StarterPlayer > StarterPlayerScripts**. Put the server source in a Script named `OneFieldResourceServer` under **ServerScriptService**. Leave the original place artifact intact. The hash binds both bundles to the assembly sources and input artifact. Verify the selected place and copied scripts as the operator.
2. Start one-player Play. In the **Client** Command Bar, use [join](../join.client.luau) and confirm empty stock and normal scene/camera at spawn. Leave input, viewport and graphics alone. Both sides expose `OneFieldResourceSession` with `State=ready`. On the **Server**, run:

   ```lua
   game:GetService("ServerScriptService").OneFieldResourceSession.Start:Fire()
   ```

3. Wait for `ReplicatedStorage.OneFieldResourceGate` in the **Client** Explorer. Record its fresh `RunId`. In the **Client** Command Bar, run:

   ```lua
   game.Players.LocalPlayer.PlayerScripts.OneFieldResourceSession.Start:Fire()
   ```

   This starts the resource route. The driver checks layout, the original character and camera, the owner stock transition, deposit hold and observed readiness. The first valid Start consumes that side's session. A Start without the matching gate leaves the client ready. If the start conditions fail or the run is interrupted, save the attempt and restart from a fresh Play for any retry.

4. When the client reaches a terminal state, copy its `Receipt` attribute from the client session in Explorer. On the **Server**, fire Finish with that exact value immediately. Copy from this Play only.

   ```lua
   game:GetService("ServerScriptService").OneFieldResourceSession.Finish:Fire("COPY-CLIENT-RECEIPT")
   ```

   If the trial changed unexpectedly, fire `Abort:Fire()` on the client. Wait for the route to unwind and use its receipt if available. If the client is absent or has no receipt, fire `Abort:Fire()` on the server. The client caps capture at 100 s and the server at 140 s. A server abort or timeout closes the gate. Pending point movement and directional input are cleared on client stop, with bounded retry. Capture and export have separate lifecycles.

5. Export one side at a time, after capture on **both** sides has ended. Mark the byte/line position in the owned disk log immediately before each command. Keep each separate, contiguous byte-preserved range through its `Resource export finished` receipt, including original prefixes and line endings. Wait for `ExportState=complete` and record the receipt count and export time. Retain incomplete attempts separately. Each side allows two export attempts before Discard. Run these in their respective Command Bar contexts:

   ```lua
   game.Players.LocalPlayer.PlayerScripts.OneFieldResourceSession.Export:Fire()
   ```

   ```lua
   game:GetService("ServerScriptService").OneFieldResourceSession.Export:Fire()
   ```

6. Hash both attempt ranges and run the reader. Then invoke `Discard:Fire()` on the client and server session paths above. Confirm both session folders and the replicated gate are gone. Stop Play and confirm both sides are unloaded. Keep only owned diagnostic output with the recorded pins.

   ```sh
   sha256sum "$CLIENT_LOG" "$SERVER_LOG"
   node tests/studio/resource/analyze.mjs "$CLIENT_LOG" "$SERVER_LOG" \
     "$RUN_ID" "$PLACE_SHA" "$COMPANION_SHA" > "$OUT/resource-summary.json"
   ```

Exit 0 means the resource trace is interpretable as a diagnostic pair. Exit 1 means pairing or completion failed. If one side is intact the reader can still summarize its local evidence under `unmeasured`. Treat the run gate, copied receipt and checksums as provenance and transport checks for a trusted operator-owned session. Shipped runtime and physical hardware require separate validation.

## What the data covers

Each side takes one immediate sample, then schedules the next read one second after the previous read completes. Delays create gaps without catch-up reads. The initial join and everything before each sampler started are blind. The summary reports the first and last sample bracket, terminal time and gaps greater than 1.5 s between consecutive read brackets. The 1.5 s cutoff identifies cadence gaps and carries no performance target. Every interval between sample reads is unsampled.

| Field | Ordinary permission and scope | Unit |
| --- | --- | --- |
| `Stats:GetTotalMemoryUsageMb()` | Client and server, OS-reported current engine session memory. A local Play session can include editor or shared process overhead. Do not add the two readings or infer isolated allocations. | MB as documented |
| `Stats.InstanceCount` | Client and server, instances in memory on the reading side. Streaming can affect the client independently. | count |
| `Stats.DataSendKbps`, `Stats.DataReceiveKbps` | Client and server, approximate aggregate data rate of the reading engine side. The API documents kilobytes. Server readings cover that server context only. | kB/s |
| `Player:GetNetworkPing()` | Local player on the client or sole enrolled player on the server. The engine reports isolated round-trip latency. Studio loopback can read zero. | seconds |
| `Stats.SceneDrawcallCount`, `Stats.SceneTriangleCount` | Client scene only, when the ordinary client exposes valid numeric values. The export marks them wrong-side on the server. | count |
| `Stats.HeartbeatTime`, `Stats.PhysicsStepTime`, `Stats.MovingPrimitivesCount` | Server workload indicators for scheduler update, physics update and moving simulated components. The export marks them wrong-side on the client. | seconds, seconds, count |

The companion itself is Studio-only. The field list uses ordinary local-client and server APIs documented by the pinned `@rbxts/types` bindings. Per-field read errors can include insufficient capabilities or unavailable members, and invalid or missing values become `unavailable`. `wrong-side` fields are never queried. Numeric zero remains a sample. The maximum is a sampled high-water mark, with its 1-based sample row. It cannot establish the peak between reads. Engine metrics may describe cached counters or an engine-defined observation window. The read brackets date the reads.

Protected StatsItem access is outside this procedure. Reading child counters via plugin-secured `StatsItem:GetValue()` or `GetValueString()` would require a separate decision about the execution context and metric semantics. Use of internal frame IDs, loss, per-player data rate, GPU measurements, server CPU utilization and memory budgets remains outside this evidence.

## Phase alignment and comparison

Client sample reads and sparse route anchors share one local monotonic clock. Only a row whose entire read bracket lies strictly between consecutive anchors in the same lap is counted in that phase. Rows on a boundary, between laps or outside the route are counted as unassigned. The log keeps the raw brackets and all phase anchors.

The server begins before its gate permits the client to start. The operator transfers the terminal receipt only after the client route ends, and the server must still be collecting when it accepts Finish. This brackets the client route causally inside the server capture under the stated procedure. Client and server local clocks have independent origins. Their offset and synchronization error are unmeasured, so the reader explicitly rejects server-phase assignment. The server high-water mark covers its entire sampled envelope, including operator lead-in and tail.

Compare new resource trials as separate whole artifacts under matched build, route, scene, viewport, graphics, network and thermal conditions. Report counts, gaps, supported fields and phase coverage next to any comparison. The 0519 ON/OFF/cancellation records retain their original timing conclusions and run identities. A later control comparison requires fresh matched trials and a common independent measurement procedure on both arms. Budget-phone/tablet and sustained overhead, early join, thermal effects, real touch, device and intended-load measurements remain open.

The `FARMSTATS1` format checks exact side, run, variant and build, sequence, per-record SHA-256, terminal counts, terminal receipt and completion of both sides. An 896-byte ceiling applies to the whole printed message. The disk reader allows up to 124 prefix bytes and LF or CRLF, with a 256 KiB limit per attempt. The capture holds at most 100 client samples, 140 server samples and 64 client phase anchors, for at most 166 client or 142 server protocol records plus one receipt per export. Export yields every 32 records after collection. Real disk transport and cleanup in Studio still need the disposable Play check.
