# COA-41 · Check maximum envelopes against all six transforms

**Done** · [Task index](../README.md)

Parent: [COA-17](../building-footprints/summary.md)

On `develop`: [PR #11](https://github.com/coalio/grow-a-farm/pull/11) · [cc02f480](https://github.com/coalio/grow-a-farm/commit/cc02f4802dddd56e100be26ce994ca19e5bc4e33).

## Objective and scope

Check transformed starter and expanded envelopes, including complete fence caps.

## Decisions and verified results

The correction reduced 36 starter intrusions to zero with 120 joins intact. The rebuilt scene `2cb28b51f39822e3b93edb36e3d110ba9774c312156cc554160cd58731f02b1a` passed 18 layout checks and rejected the cap control. Minimum recorded clearance: 0.010 stud.

## Files and evidence

[Evidence inventory](artifacts/README.md)

## Limits and next action

Recheck affected sweeps on the corrected geometry before timing. This is static fit, not live transport.

---

## Historical implementation notes

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Offline result

The original reviewed graybox reproduced 36 starter overlaps, six on each of Birch, Bramble, Pine, Aspen, Stone and Willow. The corrected rebuild clears the 36×36 starter on all six farms, and opening, first-core and full fit pass on every farm. The measured starter margin is 0.010 stud and the confirmed rail coverage is 120 end joins. The separate Willow edge-only negative still strikes F. The corrected scene and matching full-height private COA-50 overlay are offline candidates for later isometric review. This record accompanies the candidate through independent native review and Stop.

## Provenance and scope

- Ubuntu-22.04, `.`, `fix/six-farm-field-clearance`, base `a8e44170a113209b171bf9a671cce4633a3fd189`. Native root `[local run ID]` continues under 1938 turn `[local run ID]`. Admission and native context attest normal/default and xhigh.
- The protected SessionStart fingerprint was `c3a2358d1755cac5eb70cbddec2d53dca079147ad7367b0fa468f4f1ee1416c2`. Before applying the fixture, 1852 matched all 196 source and 91 dirty paths by mode, size and SHA-256 on the admitted baseline. The 19-path 1801 reviewed task diff was 106345 bytes with SHA-256 `23970f525e61d9d8b5376a2584d0e9001a2013dfe6912f059c6cc094bf89f5bc`. `git apply --check -` and `git apply -` used the same verified bytes after startup, once and unstaged. Git reported two inherited blank lines at end of file. Exact read-back kept those bytes and matched all 215 source and 110 dirty paths to the signed 1801 inventory SHA-256 `9651c1af2584df60f3cbe890f447cd05372864f1aa0f60d977fbcb442411c685`. The combined reference was never applied.
- The 1852 native turn `[local run ID]` was interrupted after the 12-second Hermes timeout under the then-current stop rule. The independent sample at 01:07:29 UTC showed 37% Weekly remaining. The closed history records 41 commands and 73 native items. No independent review or accepting Stop had run. Under the explicit 1938 continuation grant and amended telemetry rule, the resumed root matched held fingerprint `9864015b539e6f9fcdf9e806b1b9c661262579a65f672a5d95d190b9c81bf7e5` across 218 source and 113 dirty paths by path, mode, bytes and SHA-256. It reconciled the 196/91 initial baseline with the 1801 inventory and rehashed the separate build outputs. The index remained empty. Quota values in this record are observations at their recorded times.
- The [1801 summary](summary-0101-1801.md) records the earlier result. Its artifacts and the [1852 logs](artifacts/) are retained. The continuation performed the additional comparisons and checks listed below using the held bytes. It did not reapply a patch or replay the build. The controller owns protected manifests, supervision evidence, and the geometry-only, fixture/evidence, cumulative task and combined exports.
- The sole inherited source delta from SessionStart is the [cap-placement hunk](../../tools/build/six-farm-graybox/plots.luau#L202). The 1938 read-only comparison reconstructed that original file from the pinned accepted COA-31 task-diff entry and matched its inventoried bytes before comparing the hunk. Fences still use the survey frame `(r,Y,-i)`, a proper bank rotation. The builder offsets posts 1/2/5/6 by +0.05 stud in entrance-local r and posts 3/4 by −0.05. Its inputs and output are independent of COA-41 tests and camera code.

## What the comparisons establish

The private [COA-41 fixture](../../tests/integration/six-farm-envelope-fit/README.md) validates the corrected scene pin and the original placement pin before deserializing. It checks actual caps against the starter boundary and checks every collidable cap as an obstacle in route and occupancy tests. The earlier cap substitution and seed-cover exemption were removed. Open and closed collision classifications retain their 0.001-stud tolerance. The test covers all 144 starter cell centers and indices per plot, inclusive seed and closed D boundaries, worker and visitor access, all port returns and the 10-stud travel headroom. It checks 19,795 base grade samples per plot and 910 extra samples per first-core case.

- The [binary comparison](artifacts/chunks.log) found the header and 81 entire chunks identical. The remaining Part.CFrame chunk kept class/length, rotations, and X and Y arrays byte-identical after decompression. Exactly 36 of its 5,814 world-Z entries differ. This comparison covers serialized properties outside Lune reflection too, including the other class placements, parentage, names, attributes, part dimensions, anchors, collision/touch/query and visual settings, route marks, signs, streaming and lighting. It applies to the pinned Rojo binary format and these particular files. It does not measure engine-derived state.
- The [reopened scene comparison](artifacts/delta.log) matched 12,200 instances including root by names, classes, parents and child structure, and 11,590 unchanged object CFrames component-for-component. It bound the 36 changed entries to the named cap parts on all six correct rotations and checked signed 0.05-stud displacement, with a 0.00002-stud bound only for serialized Z rounding. The observed magnitudes were 0.050003052 or 0.050018311 stud. An earlier exact comparison to an in-memory nominal CFrame exposed the Bramble/Stone float conversion, so the test now uses that narrow serialization bound and retains exact comparison elsewhere. The cap-size check compares to nominal at the existing 0.001-stud tolerance and the actual Size bytes are identical. Both rail heights engage all five pairs of caps on each plot, including the two near corners and the S front rail. Every end face and a second cross-section 0.1 stud inside the rail fit inside its cap.
- Before and after, G measures 18.000 studs, F measures 7.320 with 0.160 per shoulder around the 7.000-stud band, and the S stop center lies 0.550 stud ahead of the front rail. All six plots passed the field, row/inverse and D checks before and after. The 1938 comparison matched the original 36 BLOCKED rows byte-for-byte to the 1801 transcript. It matched all 18 ACCESS rows against the corrected fit and overlay logs after replacing the old overlap count of six with zero. The unchanged graybox suite and its bay and sign modes matched the original and corrected outputs, with only the printed scene digest differing.
- The distinct cap control moves Willow FieldPost-1 −0.25 in local i. It starts clear, intrudes 0.090 stud across the upper edge of F, and leaves the centerline clear. `--cap-red` exits 1 with `6 Willow F 7-stud protected route intersects FieldPost-1`. `--controls` expects that failure and exits 0. The old graybox and the raw wheat place each failed at the corrected scene pin in overlay mode before any geometry or export. In 1938, comparing the original scene to itself also failed both delta tests for missing motion.

## Files and exact build identities

All paths are repository-relative. Full hashes are also recorded in [verified-0101-1938.sha256](artifacts/verified-0101-1938.sha256).

| File | Bytes | SHA-256 |
|---|---:|---|
| `dist/coa41-0101-1852/six-farm-graybox-before.rbxl` | 242977 | `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43` |
| `dist/coa41-0101-1852/six-farm-graybox-corrected.rbxl` and `dist/six-farm-graybox.rbxl` | 242982 each | `2cb28b51f39822e3b93edb36e3d110ba9774c312156cc554160cd58731f02b1a` |
| `world/six-farm-graybox/placement.json` | 8779 | `be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793` |
| `dist/coa41-six-farm-envelope-fit-0101-1852-full.rbxm` | 2760 | `88ab3078c9f89f07367fc9903ec10fa8fbbcad973498fd0e0652a1da372a98f9` |
| `dist/raw/grow-a-farm.rbxl` and `dist/grow-a-farm.rbxl` | 108028 each | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| `dist/place-audit.json` | 1319 | `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f` |

The second corrected build was byte-identical. The full-height overlay was exported and reopened twice with byte-identical results. Its root records both scene and placement SHA-256. Its six plot models carry their matching PlotId, PlotFrame and zero StarterCapOverlaps annotations. All 114 occupied and 126 interaction volumes kept the fixture-derived positions, orientations and dimensions on reopen. They are anchored and have collision, touch, query and shadow casting disabled. The raw and final wheat files reopened independently with their original pins. The production checks found the expected wheat spawn and runtime mounts and excluded graybox, overlay, fixture and test content. The fresh apply report is `no_candidates` with all six validation statuses passed.

## Validation by run

See [commands, exit codes and transcript locations](artifacts/verification-0101-1938.log). The 1852 run created the original and corrected scenes, reproduced 36 overlaps before the builder edit, checked the intended movement and repeat build, ran the corrected fit controls and inherited graybox checks, reopened the overlay twice and ran the ordered production regression. The 1938 run matched the held candidate, rechecked the artifact pins, compared the old and corrected route and sign results, compiled the fixture, verified wheat separation on both pinned artifacts and exercised the two same-input negatives. No source changes were needed for these continuation checks.

## Performance and remaining acceptance

The builder still creates the same static review instances and uses the same physics, streaming, rendering and script configuration. The one-time offsets add no per-frame logic, live allocations, remotes or server work. The only plausible engine difference is contact behavior next to the changed caps. Reducing cap sizes could clear the boundary, but would change the serialized silhouettes and collision envelopes and reduce rail-end coverage. Offsetting the existing primitives preserves their dimensions with verified engagement.

The separate review overlay can add 240 visible parts and 126 translucent volumes when fully shown. Hiding interaction volumes reduces overdraw. Showing a single plot reduces the working set while making cross-plot occlusion harder to inspect. Full opaque maximum volumes preserve roof and facade occlusion that a wireframe-only view cannot show. The offline fit scans static obstacles by plot with broad-phase bounds before narrow phase. A plot-local spatial bin could reduce work on larger fixtures at the cost of boundary indexing and extra state.

Studio traversal, actual collision and rail seams, route and sign readability, camera occlusion, touch and physical device performance remain pending. Later isometric checks should cover both directions at the gate and F/S, especially at the near corners, plus the long Willow route and the matched full-height overlay on each bank. Camera work is owned separately. A budget Android phone and real tablet still need matched baseline and candidate runs with the same viewport, graphics, route and density, measuring sustained frame p95/p99, memory, join time and streaming behavior. Offline sample counts and identical wheat hashes provide no device acceptance.

## Native review boundaries

Only the mandatory Stop-routed roles may review this candidate. Use fresh independent roles from the same parent, without inherited history, at xhigh and normal/default. Read `AGENTS.md`, `ARCHITECTURE.md` §§2 and 6–9 and the complete actual protected session delta, including untracked files and modes. The 1801 inventory and the 1852/1938 admission history are the reference for pre-existing paths. Trace the survey through the builder and reopened outputs, then the scene/field/route/occupancy, overlay and production isolation paths. Inspect the exact before and after files and review mobile alternatives under §9.

Conduct is read-only, including all shell side effects. Set `GIT_OPTIONAL_LOCKS=0`. In-memory checks on the frozen files are permitted. No edits, builds, cache or receipt writes, permissions, MCP or Studio, other trees, network, settings, staging, commits, publication or further agents. Both supervisor stop markers and a measured threshold of ≤3% remain binding. Route actual blockers or decisions privately to Amber through the existing monitored handoff. The matching same-parent conclusion and successful final native Stop provide the acceptance record.
