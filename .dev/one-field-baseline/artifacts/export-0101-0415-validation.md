# COA-9 export 0101-0415 validation

Native WSL at `a8e44170a113209b171bf9a671cce4633a3fd189`, Node 24.14.1, npm 11.11.0, Lune 0.11.2 and Rojo 7.8.1. Commands, expected and observed exits, modeled exports and build receipts are local to ignored `dist/export-0101-0415/`. The programmatically counted `candidate-` ledger has 87 entries, 65 success and 22 expected refusals. All matched. Prior iterations and original failures have separate files. The historical 0300 validation artifact is untouched.

## Reproduction and rejection

| Check | Observed |
| --- | --- |
| Old generated short ON through real exporter, 70-byte Studio prefix and modeled 1,022-byte disk clip, actual analyzer | 359 ordered records, 324 clipped, 1,088-byte maximum message and surviving END. Unclipped output verified. Clipped output exited 1 with checksum mismatch. |
| Read-only original 0350 ON first and retry | Both exited 1 with checksum mismatch before and after repair. Both have 274 records and 248 invalid checksums. The first disk digest is `b455df0d93e10f50d43838c66f9f67e5d287b191596437beb90fdc06225e8dbe`. Retry is `d26d31fc91623d3ff84de9c26994f094fd15e6c5611ef6fbaf161d2fa56c6963`. |
| Old motion command through independently modeled point and vector intents | Failed with a pending goal after Abort. The mock establishes a control-flow defect when vector clearing leaves the point goal active. It does not model engine braking or infer the 0350 cause. |
| Fault on setting the neutral point goal | A new regression first failed because the directional command was skipped during the fault. The final stop path attempts both commands and retries boundedly. |
| Early validation iterations | The mocked bundle verifier initially decoded only the HEAD fragment and failed on split failure metadata. Joining ordered META in the mock and independently testing the real reader fixed it. The subsequent reader command initially had no fixture because that run failed. A shell ledger batch also initially stopped on an expected exit 1 before recording it. The wrapper now records negative exits without triggering shell termination, and the complete final suite ran in a new subdirectory. |

## Final offline results

| Case under the 0350 prefix and clipping model | Records | Rows per stream | Physical bytes | Result |
| --- | ---: | ---: | ---: | --- |
| Short ON mock route | 435 | 3,887 | 388,374 | Exit 0 diagnostic |
| Short OFF mock route | 35 | 0 | 11,870 | Exit 0 observer-off control |
| Sustained ON mock route | 7,345 | 66,076 | 6,600,721 | Exit 0 diagnostic |
| First-leg cancellation | 5 | 10 | 2,358 | Exit 1 cancelled |
| Partial-registration fault | 3 | 0 | 1,622 | Exit 1 error |
| Short max-width stress | 4,230 | 24,000 | 3,533,958 | Exact decoded rows, exit 1 frame-overflow |
| Sustained max-width stress | 39,430 | 288,000 | 36,724,421 | Exact decoded rows, exit 1 frame-overflow |

Zero modeled clipping. Stress used 1,024 sparse anchors, 64-byte RunId, long floats/subnormals, maximum safe integers, long sequence/offset widths, escaped controls and multi-byte metadata/detail. Single clipped HEAD, META, MARK, RENDER, WITNESS and END lines failed independently, as did missing and duplicate lines, bad indexes, nonfinite numbers, overfull chunks and a file one byte above the 40 MiB input limit. The ceiling is 39,437 records including header and END, or 40,383,488 physical bytes at 1,024 bytes per record. That assumes room for the modeled prefix and line endings, excluding incidental log output. Short limits are 4,237 records and 4,338,688 bytes. At the sustained ceiling the 32-record batch yields up to 1,232 times. Real log rotation and throughput remain unknown.

The collector, route, bundle lifecycle and actual analyzer passed. The synthetic timing fixture retained 742.125 ms in both profiles. One-sided losses at startup, within capture and shutdown, and uncoalesced shared loss, were refused. A shared loss coalesced into the same delta remained byte-identical to the stall fixture and left frame continuity unmeasured. Focused ESLint and syntax checks passed. `npm test` passed architecture, lint and 11 unit tests. `npm run build` produced a fresh `no_candidates` apply report with six passing checks. `npm run test:place` reopened the serialized result and verified production mounts and test isolation. An independent check confirmed the report revision, artifact sizes and digests, 132 source-map nodes and 66 path mappings with no test path.

## Pinned artifacts

| Artifact | SHA-256 |
| --- | --- |
| Raw and validated final place | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| Apply report | `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f` |
| Instrument source | `97ccbcc65b4ea28b8084713ca8910b6d7101d20eca822b46199ff264e865627e` |
| Short ON bundle | `59073abeda2016a40183119664252bd233cbfb059313714bbb0df31533c24067` |
| Short OFF bundle | `f3ed592cb064eb89fd52d009a09ca0cc5d5800cf4b13b05071fc752f37d6a903` |
| Sustained ON bundle | `720df475cb2163dcb7f98ad19e3f8049b99b0408c47f15e19c7c1e7788a7fc1a` |

Both generation passes matched byte for byte for each variant. Commands for separate operator testing are in the [baseline guide](../../../tests/studio/BASELINE.md). The proof and bundle were compiled offline. No live Studio, real device, load, telemetry, publishing, staging or releases ran in this increment.
