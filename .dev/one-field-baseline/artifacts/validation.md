# Offline validation

Native Ubuntu 22.04 with Node 24.14.1, Lune 0.11.2 and the pinned Rojo/Wally PATH. npm used offline mode with cache and temporary paths confined to ignored `dist/coa9`. The commands below ran at worktree root. No Studio, external network, device or production actions were performed.

| Command | Exit and result |
| --- | --- |
| `lune run tests/studio/test-sample.luau` against original sampler | 1. Intended behavioral RED, zero PreRender and one Heartbeat subscription. |
| `lune run tests/studio/test-sample.luau` | 0. One stream, ordered raw stall, success/error/cancel/frame-cap/marker-cap/duration-cap cleanup and fresh retry. |
| `npm test` | 0. 46 modules and 97 dependencies checked. Source ESLint passed. All 11 unit tests passed. |
| `npm run build` | 0, twice. Fresh apply report with `no_candidates` and all six gates passing. Both copies match the approved raw/final SHA. |
| `npm run test:place` | 0. Serialized entry points and framework verified. New exclusion checks cover probe names and its export/source tokens. |
| `rojo sourcemap default.project.json --include-non-scripts -o dist/coa9/default.sourcemap.json` and map inspection | 0. No tests, dev logs, generated bundle or Lunit in 66 mapped paths. |
| `node --check` on the three new MJS files, ESLint with `no-unreachable`, `no-unused-vars` and `no-undef` | 0. |
| `lune run tests/studio/test-route.luau PROFILE dist/coa9/PROFILE.log`, then `node tests/studio/test-analyze.mjs PROFILE dist/coa9/PROFILE.log` for short and sustained | 0. Both repeated exports match byte for byte. Analyzer asserts nearest ranks, separate active/waiting and phase/late results, observed stock revision gaps, and stalled frame retention. |
| The same short commands with `dist/coa9/short-off.log off` | 0. Zero frame rows, 22 anchors, valid export, result explicitly unmeasured. |
| `node tests/studio/analyze.mjs` on CLI positive and missing-END fixtures with their intended provenance | 0 on sustained and observer-off fixtures. 1 on the truncated file with JSON reason `missing end record`. |
| `node tests/studio/bundle.mjs dist/grow-a-farm.rbxl PROFILE on\|off`, then `lune run tests/studio/check-bundle.luau` | 0 for short on/off and sustained on. Luau compiles without any required disk modules. Actual Studio startup/export remains unmeasured. |
| `sha256sum -c dist/coa9/inherited.sha256` and COA-6 approved-input manifest | 0. 41 inherited files plus 28 approved-input entries matched. |
| `git --no-optional-locks diff --check` | 0. |
| Session scope and untracked whitespace inspection | 0 after trimming a trailing blank line from the captured RED text. 17 scoped paths, no staged entries, and the full inherited inventory remained present. |

Analyzer rejection fixtures change the checksum, order, record counts, end record, kind/phase, waypoint, marker index, observed readiness, provenance, units, observer result, clock and frame identity. They also test dropped and repeated frames, cancelled and overflow captures, invalid/zero/infinite intervals and a terminal gap. These are synthetic mutations and do not assert real engine cadence.

The short synthetic export has 2,760 frames and 22 anchors. The sustained export has 65,774 frames and 517 anchors. Warm-up covers 8 complete laps and 186.567 s. Measured covers 39 complete laps and 910.342 s. The early and late complete-lap subsets contain 13 and 12 laps. The 742.125 ms input appears in the measured and late maxima. Measured p50/p95/p99 are each 16.6667 ms by construction. These values are fixture facts.

- Validated raw/final place SHA-256 `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`
- Validated place report SHA-256 `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f`
- Bundled capture sources SHA-256 `5a4a8d2830016137262edc7600e9fb0a5312d84db290a07ab91c78efd3b7e8da`
- Deterministic sustained export SHA-256 `f35c315be03f77ed11a3519f9c8c5bb0d7aa7a44eb00da050065ed5446e46bec`
