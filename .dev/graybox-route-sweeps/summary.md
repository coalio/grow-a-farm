# COA-53 offline S transfer · run 0101-1909

> **Checkpoint:** Accepted offline for the original COA-31 scene only. The loaded front touches S, then reverses before turning. 895 clear and 56 expected negatives. Independent review passed; parent reporting failed and project acceptance was separate. Repeat on the corrected fences before timing.

## Historical implementation record

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Scope and provenance

This continuation implements the COA-40, COA-30 and COA-52 service transfer contract in `tests/integration/graybox-route-sweeps/`. S is the wheat handoff face on each plot. The south circulation link is a separate route. The loaded proxy remains 4 studs wide, 4 studs long and 8 studs high. Production mounts, geometry, plot frames, route and apron bounds, and the strict collision and floor comparator retain the inherited contract. The only generic motion addition is a straight segment with an explicit body heading.

[Materialization evidence](artifacts/materialization-0101-1909.json) binds the controller admission to this native root and turn. All 196 startup source paths and 91 dirty paths matched the ordered COA-4, corrected COA-5, COA-6 and accepted COA-31 inputs. The prior native gate pinned four unloaded threads and the prior PID was absent. The 1742 task-only patch was checked and applied once. All 213 resulting paths and all 108 dirty paths matched the prior inventory by path, size, SHA-256 and literal mode before the correction. The only mode reconciliation restored this checkout's owned single-link `fresh-apply.json` to 0600. The original file was a separate, byte-identical single-link file and retained its mode and ctime. The index matched before and after. Git reported nine whitespace warnings in frozen lines and the byte check verified they were retained. The combined patch was never applied.

The frozen [accepted.json](artifacts/accepted.json) is the 1742 **red** run on the accepted scene. It had 877 clear cases, 50 expected blocks and 12 unexpected S blocks. Its [seeded.json](artifacts/seeded.json), other logs and [fresh apply report](artifacts/fresh-apply.json) are also historical. The earlier i=124.5 exploration had about 0.05 stud of rail clearance. Those artifacts retain their historical bytes, including in the original tree. The 0101-1909 filenames below identify newly executed checks.

## Transfer geometry and reservation

The [runner](../../tests/integration/graybox-route-sweeps/run.py) reconstructs the marked paths in each serialized frame. The [transfer model](../../tests/integration/graybox-route-sweeps/transfer.py) verifies that the `SeedStockStop` marking and the `WH.Stock1` world attribute meet at local (−39.5, 126). It subtracts the body's 2-stud depth projected along the measured inward heading to locate the pivot at (−39.5, 124). The body spans r=−41.5…−37.5 and i=122…126. Its leading face reaches S, and the rear stays at i=122. The serialized 7-by-7 apron spans r=−43…−36, i=119…126. Edge margins left/right/rear/front are 1.5/1.5/3/0 studs. The held footprint is checked for headroom, floor coverage and at least 0.50 stud of inward clearance to the actual near face of both rail tiers.

A single modeled reservation covers the approach, apron and reserved junction through withdrawal. Arrival follows the legal left spine past the branch connection, sweeps its heading into the branch, turns inward at (−39.5, 113), and advances to the handoff. The load holds there and reverses 11 studs with its face still pointed at S. It then sweeps the actual quarter-turn at the reserved junction and follows the marked branch through the explicit turn back onto the spine. The junction's serialized 8-square leaves at least 1.171573 studs per edge around the circle enclosing every loaded rotation. The occupied-junction control uses one occupying load and blocks inbound movement, which is deferred upstream. The scenario models admission and clearance, with no live reservation scheduler.

World X,Z positions are in studs at modeled grade Y=0. Both direction columns are minima over the corresponding route, and the hold and the independently checked final straight and straight reverse yield the same minimum.

| Plot | S contact and front | Body pivot | Rear | Reserved junction | Outward | Return |
| --- | --- | --- | --- | --- | ---: | ---: |
| 1 Birch | −250.5, −302.5 | −248.5, −302.5 | −246.5, −302.5 | −237.5, −302.5 | 0.549988 | 0.549988 |
| 2 Bramble | −270.5, 27.5 | −268.5, 27.5 | −266.5, 27.5 | −257.5, 27.5 | 0.550018 | 0.550018 |
| 3 Pine | −250.5, 349.5 | −248.5, 349.5 | −246.5, 349.5 | −237.5, 349.5 | 0.549988 | 0.549988 |
| 4 Aspen | 250.5, −357.5 | 248.5, −357.5 | 246.5, −357.5 | 237.5, −357.5 | 0.549988 | 0.549988 |
| 5 Stone | 270.5, −27.5 | 268.5, −27.5 | 266.5, −27.5 | 257.5, −27.5 | 0.550018 | 0.550018 |
| 6 Willow | 250.5, 310.5 | 248.5, 310.5 | 246.5, 310.5 | 237.5, 310.5 | 0.549988 | 0.549988 |

For the later fence recheck, [the clean report](artifacts/clean-0101-1909.json) has exact serialized `serviceTransfer.<plot>.fenceParts` paths, XYZ positions and sizes, right/up/look vectors and collision flags. The 22 objects per plot include all six `FieldPost-*` objects, ten `FieldRail-*` objects across two heights, two `GatePost` objects and four outer rails. The original subtree contains zero separate caps. The source for the accepted parts is [placement.json](../../world/six-farm-graybox/placement.json#L35) and [plots.luau](../../tools/build/six-farm-graybox/plots.luau#L189). Specifically, `FieldPost-4` at (−57.8, 126.7) and `FieldPost-5` at (−21.2, 126.7) bound S's two `FieldRail-4` parts, with nominal centers at Y=0.68 and 1.82. Use the exact XYZ and Y extents in the report to distinguish the duplicate names. The source and serialized identities establish the accepted-scene binding for comparison with a later fence build. The corrected COA-41 tree was outside this run.

## Results

| Check | Exit | Observed |
| --- | ---: | --- |
| [Focused pre-change transfer check](artifacts/transfer-red-0101-1909.log) | 1 | All 12 named subtests hit their plot's `FieldRail-4` using the frozen caller. |
| [Clean scene](artifacts/clean-0101-1909.json) | 0 | 951 cases, 895 clear, 56 expected blocks, zero unexpected. |
| [Centered-stop diagnostic](artifacts/centered-0101-1909.json) | 1 | Six plots in both directions, each at the original body-center contact shown above. The exact upper-rail witnesses have about −1.45 studs signed margin. |
| [Unsafe handoff turn](artifacts/unsafe-turn-0101-1909.json) | 1 | At each corrected pivot both endpoint poses clear. The 45° intermediate pose penetrates the named rail by 0.2784 stud during the attempted 90° turn. |
| [Thin seeded Willow obstruction](artifacts/seeded-0101-1909.json) | 1 | In-memory `COA53SeedWillowParkingMerge` at (103.25, 2.75, 448), size (0.0625, 6, 0.125), hits the departure diagonal at body XZ (103.683209, 446.816791), signed margin −1.535961. Clean, occupied bypass and recovery clear, with all four recovery motions recomputed. |
| Focused geometry, recovery and transfer suites | 0 | 4 + 2 + 3 tests pass. |
| Ordered npm tests, build and serialized place check | 0 | Dependency and lint checks, all 11 units, fresh apply and required production mounts pass. |
| Graybox build and serialized checks | 0 | Ten deliberately mutated places are rejected. |
| Production reopening, original place-audit, mixed geometry and test isolation | 0 | All pass on the same inputs. Raw/final wheat each have 64 Lua source containers and the graybox has zero. No sweep test was mounted. |

The clean scene exercises avatar, shopper, loaded stock, car and truck on both banks, the six gate crossings in both directions, the I/O circuits and independent N/S connectivity, the P/L bays, 72 nominal edge cases, full and closed bays, denied merges, bypass and retries, and 30 per-plot recovery phases with fresh comparator and floor checks. All 845 plot rows outside the former S cases match the historical verdicts and witnesses. Each junction aggregate reused two turns already swept on the corrected route, reducing its new comparisons from 65 to 63. The network and connectivity tables match exactly. Willow's gate mouth clears in both directions. The exit straight after Willow P's tangent trim measures 11.84314575 studs. The Willow Studio transient in the report is the 1742 suite's historical COA-31 observation.

Two fresh runs of each of the four report modes match byte-for-byte. [Validation log](artifacts/validation-0101-1909.log) includes the commands and exits. The [verification record](artifacts/verification-0101-1909.json) records the counts, bitwise repeats and build digests. The first shell wrapper used zsh's read-only `status` variable and exited before testing. The corrected POSIX wrapper logged the real command exits. The RED wrapper's initial text-count pattern missed the witness line, so the log was checked with `rg -c 'FieldRail-4'`, which returned 12. The failed geometry assertions themselves are preserved.

## Reproduce locally

Run from the task checkout root with the existing Node and Rokit directories on PATH. Recorded tool versions were Node 24.14.1, npm 11.11.0, Python 3.10.12, Lune 0.11.2 and Rojo 7.8.1. Choose unused output names on each reproduction.

```sh
export PATH="$HOME/.nvm/versions/node/v24.14.1/bin:$HOME/.rokit/bin:$PATH"
dir=tests/integration/graybox-route-sweeps
revision="$(git rev-parse HEAD)"
npm test
npm run build
npm run test:place
sh tools/build/six-farm-graybox/build.sh
lune run tests/six-farm-graybox/check.luau
lune run tests/six-farm-graybox/production.luau "$revision"
lune run tools/build/test-place-audit.luau dist/raw/grow-a-farm.rbxl dist/coa53-audit-repro "$revision"
lune run tools/build/test-mixed-geometry.luau dist/grow-a-farm.rbxl dist/coa53-mixed-repro "$revision"
lune run "$dir/isolation.luau"
python3 -B "$dir/geometry_test.py"
python3 -B "$dir/recovery_test.py"
python3 -B "$dir/transfer_test.py"
for repetition in a b; do
  for mode in accepted centered unsafe-turn seeded; do
    python3 -B "$dir/run.py" "$mode" "dist/coa53-${mode}-repro-${repetition}.json"
  done
done
sha256sum dist/raw/grow-a-farm.rbxl dist/grow-a-farm.rbxl dist/six-farm-graybox.rbxl
```

The seeded and two S diagnostics return 1 for verified collisions. Exit 2 indicates an input or harness error. The protected alias, production output and existing report probes returned 2 as intended. The rebuilt graybox is `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43`. Both raw and final wheat are `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`. The [fresh 1909 apply report](artifacts/fresh-apply-0101-1909.json) lists `no_candidates` and all six validation guards passed. The build produced a fresh report with the same bytes as the historical report.

## Performance and review boundary

These Python and Lune tests run offline. They add no mounted code, physics work, replication, streaming state, rendering or memory cost to phone, tablet, client or server play. The existing spatial lookup and convex interval envelopes bound checks to nearby geometry and catch a between-endpoints collision with the same center. Endpoint sampling would reduce offline cost while missing that collision. A higher-fidelity 3D engine sweep would add pitch, locomotion and ground response at the cost of a different validation environment. Actual worker pivot, loaded dimensions, steering, braking, traffic policy, streaming, Studio behavior and physical budget-phone and tablet performance remain unverified.

The local ignored handoff folder `dist/coa53-handoff-0101-1909/` contains the cumulative COA-53 task-only patch, a distinct combined reference patch and byte/mode inventory. Neither reference was applied. Independent architecture review must use the cumulative task delta for this root, this record, AGENTS.md, ARCHITECTURE §§6–9 and the actual test/build boundaries. Native Stop and the same-turn conclusion are required. The controller handles native audit evidence, monitoring and unload. No commit, publication or external handoff occurred in this checkout.
