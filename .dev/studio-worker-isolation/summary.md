# COA-227 offline Studio worker isolation

> **Checkpoint:** Canceled. The offline ownership gate is archived, not a working parallel Studio workflow. Use serial Studio; do not restart this experiment.

## Historical implementation record

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Objective and scope

Implement a single-run, in-process pre-dispatch owner gate and reply adapter for a future separately authorized supervisor. Baseline `a8e44170a113209b171bf9a671cce4633a3fd189` on `test/studio-worker-isolation` was clean. The implementation, tests, and evidence are confined to this task directory.

## Adapter contract

The supervisor imports `owner_gate.py` and creates a `Gate(run, generation, deadline, a, b)`. A and B are ordered `Grant` objects with distinct tickets, positive safe-integer outbound IDs, and `Binding` objects for their Codex and discovery connections, owner, root and turn. Each handle is an opaque in-process object and compared by identity. Each gate represents one pair of attempts. Generations, tickets, and outbound IDs must be fresh across gates, including any other traffic on those connections.

- `request(native_handle, line, live, now)` accepts a full UTF-8 JSONL line with a terminating LF. Input is capped at 8,192 bytes and identifiers at 256 characters. Native request IDs are strings or signed 64-bit integers. Duplicate keys, extra fields and other profiles are rejected. The trusted `Live` observation must match the configured binding, run, generation and current call. The only dispatch consumes the lane's ticket before returning `discovery.dispatch` with the exact discovery connection and fixed JSONL bytes.
- `reply(discovery_handle, line, live, now)` looks up pending state by that connection. Only the reserved outbound ID can correlate with the native ID, call, turn, root, ticket and lane held in that state. Different lanes may use the same native ID. A pending reply terminates the attempt. Only an exact JSON-RPC success with one MCP text item holding a JSON object with exactly an empty `studios` array yields `discovery.empty`. The result may omit `isError` or set it to false. Ambiguous formats and a nonempty list fail closed. This response profile is a fixture-backed integration assumption.
- `observe(native_handle, live, now)` lets the supervisor invalidate state before a reply or at a deadline. All times are integer ticks on the same trusted monotonic clock. Previously observed expiry, loss of authority or a call change while pending seals the lane. Renewed coverage must overlap the previous observation. A reply must also arrive before the original dispatch cutoff.
- A routed receipt is the Codex `result` envelope for the original native request ID on that same native handle. Its text is a fixed outcome code. The adapter distinguishes control outcomes, JSON-RPC remote errors, remote tool errors, remote protocol failures and nonempty discovery. It returns no routing instruction on pre-dispatch rejection, unbound or unsolicited input, or lost authority. An unexpected or malformed reply on an authorized pending connection can produce only a failure receipt for that connection's own pending call. There is no automatic retry or pair advancement.

## Supervisor responsibilities and private handoff

Serialize calls to the adapter on the owner side, retain authentic process and pipe identities, preserve true frame provenance, and reserve fresh outbound IDs. Validate the actual current native call against owner-side evidence, actively report disconnects/deadlines/revocation and lapses in continuous guard or monitoring coverage, and recheck authority at the actual transport boundary. Bound input framing before buffering, and send each dispatch or receipt at most once to its returned handle. Retire the affected grant on any failure and enforce the overall pair barrier independently. An empty discovery receipt describes one correlated result only.

The future controller must prevent alternate tool paths and independently verify the exact native and discovery wire profiles before enabling the adapter in a live supervisor. The adapter has no I/O, process control, guard, clock source, editor actions, or integration setup. The retained authorization covered fixture validation only. For Amber through the supervising controller, the future target is the wire profile on the separately authorized dedicated connections. The action would be verification of the profile and provenance before use. The risk is false correlation or a valid response failing closed if the profile differs. Keep this integration offline until the controller can establish those facts.

## Changed paths and evidence

- `artifacts/owner_gate.py` holds the callable stdlib adapter.
- `artifacts/test_owner_gate.py` holds 16 deterministic unit tests.
- `artifacts/validation.md` records exact red/green and worktree validation commands, diagnostics and results.
- `summary.md` records scope, integration guarantees and limitations.

The Python suite, `npm test`, `npm run build`, and `npm run test:place` passed. The production Rojo map and the CI and release artifact definitions exclude the task directory. This change adds no Roblox runtime work, replication, asset content, or phone/tablet cost. Device tests and live wire validation were outside the authorized scope. The offline gate holds two lane records and at most two pending requests. Frame parsing is bounded by the configured byte cap, with no scheduled tasks or accumulating replay table. Independent architecture review and the final conclusion follow the native Stop gate.
