# COA-9 resource coverage 0101-0606 validation

Native Ubuntu 22.04, `test/one-field-baseline` at `a8e44170a113209b171bf9a671cce4633a3fd189`. Node 24.14.1, npm 11.11.0, Lune 0.11.2 and Rojo 7.8.1. The approved 65-file SessionStart fingerprint was `77cc54c770abd0e47001fdd8366933b1723dddcc9551ead05800c326929d1869`. npm ran offline with cache and temp under ignored `dist/stats-0101-0606/`. The task did not run real Play, a device or profiler, or stage or publish anything.

## RED and GREEN

| Check | Observed |
| --- | --- |
| `lune run tests/studio/resource/test-bundles.luau "$B/one-field-resource.client.luau" "$B/one-field-resource.server.luau" "$F"` | Initial exit 1 because the new bundles did not exist. Later mock failures exposed an empty-log assumption, an active-export assertion mistakenly applied after an immediate route failure, and an injection that faulted both sides. Corrected cases ran the assembled scripts and reused driver with two clocks, exit 0. |
| `node tests/studio/resource/test-analyze.mjs "$F" "$P" "$S"` | Node child-process spawn returned EPERM. The test now exercises the same exported CLI entry, plus independent executable CLI commands. Before the reader existed the import failed with exit 1. The first reader run exposed masked assertion messages. The final suite exited 0. |
| Resource values | The mocks retained zero receive and zero loopback ping. Throws became `read-error`, NaN became `unavailable`, wrong-side access was not attempted, and missing fields had null high-water marks. |
| Route and lifecycle | Completed two mocked laps through the inherited driver. Exercised duplicate Start, absent side, non-Studio runtime, waypoint and capture timeout, departure, server abort, neutralization retry, script destruction and terminal-only export. Confirmed no pending work, gate, session folders or command/destruction handlers after unload. An incomplete export was preserved and the retry verified independently. |
| Transport and alignment | Refused clipped HEAD/PHASE/ROW/END, missing or repeated records, mixed attempts, wrong side/build/variant/source, wrong or missing receipts, invalid phases/counts/clocks/metrics and oversize messages/files. Accepted the 70-byte prefix and CRLF model. Excluded boundary-crossing rows and declined server-phase attribution. |

The ignored `dist/stats-0101-0606/candidate/final-commands.status` and `0519.status` contain the executed commands and exit codes. The reproducer is `dist/stats-0101-0606/validate.sh`. Here `B=dist/stats-0101-0606/bundles`, `F=dist/stats-0101-0606/fixtures`, and `P` and `S` are the place and companion hashes below. The initial inventory attempt used an absent `python` executable. `python3 -B` captured the hashes and modes before repository edits.

## Final checks

- `npm test`, `npm run build` and `npm run test:place` exited 0. Architecture, repository lint and 11 unit tests passed. Build reported `no_candidates`, emitted a fresh report with six passing validations and reproduced the pinned place. The unchanged sampler, movement cleanup, short route and timing analyzer regressions exited 0.
- `node_modules/.bin/eslint tests/studio/resource/*.mjs`, `node --check` on each new Node file and `lune run tests/studio/check-bundle.luau "$B/one-field-resource.$side.luau"` for `client` and `server` exited 0.
- `rojo sourcemap default.project.json -o dist/stats-0101-0606/candidate/grow-a-farm.sourcemap.json` and `lune run tests/studio/resource/check-place.luau dist/grow-a-farm.rbxl dist/stats-0101-0606/candidate/grow-a-farm.sourcemap.json` exited 0. The serialized place contained no resource test objects or script signatures. The 65 source-map paths excluded the tests.
- Direct `node tests/studio/resource/analyze.mjs CLIENT_LOG SERVER_LOG RUN_ID PLACE_SHA COMPANION_SHA` exited 0 for the completed, gap, prefixed CRLF and recovered-export pairs. The four clipped kinds, cancelled client, missing client and late scheduler returned exit 1 as expected.

| Mock case | Client samples | Server samples | Observation |
| --- | ---: | ---: | --- |
| Complete | 47 | 86 | 22 client anchors. Client 46.35 s, server 85 s including the simulated lead and tail. Client/server 71/88 protocol records, 557/500 maximum message bytes. |
| Gap | 44 | 86 | Client gap from 9 to 13 s. Draw/triangle reads denied/invalid. |
| Cancelled | 1 | 86 | Client cancelled 0.4 simulated seconds into a pending first leg. |
| Missing client | 0 | 140 | Server timed out at 140 simulated seconds. 142 protocol records. |
| Late scheduler | 3 | 6 | Client timed out at 101 simulated seconds after a stalled dispatch. |

The table is synthetic. Bounds are 100 client and 140 server samples, 64 client anchors, 166/142 protocol records plus a receipt, 896 whole-message bytes and 256 KiB per reader input. The [operator guide](../../../tests/studio/resource/README.md) gives field units and describes clock, phase and sampling limits.

## Artifact and evidence pins

| Artifact | SHA-256 |
| --- | --- |
| Raw and validated place | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| Apply report | `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f` |
| Released sampler sources | `97ccbcc65b4ea28b8084713ca8910b6d7101d20eca822b46199ff264e865627e` |
| Released analyzer | `9da3bccf61fcab9c9f20d0bd6434a329379bef48a5da15ff08fd1a4a2702b9bc` |
| Resource companion sources | `35e734311366f1782aa53729bcb91f63f1480d02b49860de839102d099c952d9` |
| `$B/one-field-resource.client.luau` | `3563dd3f788b7082f78b645436b18eaf3536a7fb1b7b568c9ba3bef3b6907d51` |
| `$B/one-field-resource.server.luau` | `8b40e0376dfe09b561a803e4169984c8b24792a77d9d12aee29a2d492d38c3ee` |

The three specified 0519 ranges matched their pins. The pinned reader ran the exact supplied commands read-only.

| 0519 mode | SHA-256 | Observed |
| --- | --- | --- |
| Short ON | `bf9b5ecf63e34c1dcffb1564490feca6a67b684d1ea867b4138c1719b6c7befe` | Exit 0 diagnostic, qualification unmeasured, 22 anchors and 2,996/2,996 callback rows in 49.947284 s. |
| Short OFF | `4c59437bfce567d6673e0622efdf95addecd52995d437f3d87c3d3807c6225d0` | Exit 0 observer-off control, 22 anchors and zero observer rows. |
| Cancelled | `099602d4ff60413340119025ee57df84a2465e9f4263bdfbd2d8da759127d1d7` | Exit 1, capture status cancelled, actual cancellation behavior unmeasured. |

Engine readings, disk transport and unload remain pending a separate real Play. The native Stop workflow independently reviews the exact session delta. The controller owns SHA-bound exports and handoff.
