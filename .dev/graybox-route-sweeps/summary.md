# COA-53 graybox route sweeps

> **Checkpoint:** Original failing control: loaded movement crossed FieldRail-4. This is not the final stock transfer test.

## Historical implementation record

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Objective and scope

Add a standalone, deterministic offline check of role clearance and traffic recovery on the frozen COA-31 six-farm place. Implementation and evidence are local to `tests/integration/graybox-route-sweeps/` and this task record. The worktree is `test/graybox-route-sweeps` at `a8e44170a113209b171bf9a671cce4633a3fd189`. The controller admission file was visible before writes or builds and recorded fingerprint `422d1bd31b98f2f88e221764a685260fdcc0f37161329d42a04077cea94fcfb4`. The read-only [frozen input check](artifacts/frozen-inputs.log) matched the 196 COA-31 inventory files by length, SHA-256 and mode, including all 91 inherited changes. The index has no staged paths.

Context was taken from the assigned COA-53 ownership and Library summary, COA-52's route directions and stops, COA-40's facility interfaces, the accepted stud schedule and COA-31's 1648 walk observations. Local references include [placement](../../world/six-farm-graybox/placement.json), the [operator guide](../../world/six-farm-graybox/README.md) and the [baseline graybox suite](../../tests/six-farm-graybox/check.luau). The existing production and graybox mounts are independent of the standalone test.

## Method and limits

- [Lune extraction](../../tests/integration/graybox-route-sweeps/export.luau) accepts only the pinned graybox digest. It reads the actual collidable primitive transforms, actual plot frames, route and crossing marks, site ports and vehicle chevrons. Curves and local widths come from the pinned placement JSON and the test checks the serialized guide chords, marks and directions. The base scene has 10,056 collidable primitives.
- [Route definitions](../../tests/integration/graybox-route-sweeps/routes.py) and the [runner](../../tests/integration/graybox-route-sweeps/run.py) cover six keyed plot frames and five roles. They exercise all six gate crossings in both directions, the complete I/O circuits and both N/S links in both directions, connections for all fountain slots and gates when either link closes, and separation of I/O when both close. They sweep site contacts, the loaded stock paths and junction pivots, visitor admission, queue, spill and exit, and the legal direction of the full C/T loops and P/L branches. For each bay the suite sweeps the actual + to − movement, occupancy at +, closure, failed merge, the hold at −, through bypass and a clean replay. Full through circuits allow a later retry in the same direction. Each direction, case and report key is required.
- Avatar and shopper use a centered 3-stud-diameter, H8 envelope. The loaded stock envelope is a center-pivot 4-wide by 4-long, H8 box. The plan defines the 4-stud width and H8 limit. The fore-aft length and centered pose at S are explicit modeling assumptions. At the HQ and ST solid interfaces the leading face stops at the actual contact. Car and truck use centered tangent-heading boxes of 4 × 5.5 × 6 and 4.5 × 6.5 × 8 studs (width × length × height). Bay turns are 45° and use R4/R5 tangent pivots. P/L straight edges and rounded joins are swept at the exact nominal boundary, with a 0.00001-stud probe radius for a finite polygon. A contact within 0.003 stud is allowed. Both − and + marks represent successive positions of one vehicle.
- [Geometry](../../tests/integration/graybox-route-sweeps/geometry.py) projects height-clipped convex collision solids and the actual wedge slopes. Upright cylinders use a circumscribed 128-gon, with excess below 0.0022 stud for the pinned scene radii. The 64-gon actor disk has less than 0.002 stud of excess. Each straight interval uses its exact convex translation hull, split at a maximum of 12 studs for spatial lookup. Curves and pivot turns use at most 2° initial intervals, the hull of the two oriented poses and a bound on vertex sagitta. A possible obstruction is refined down to 0.03125° when needed. A blocked turn needs an intersecting pose, otherwise an unresolved interval is a failure. Straight-interval overlap is solved continuously, with an actual pose sampled from the resulting overlap interval for the witness. A blocker can be thinner than the interval. The no-gap check subtracts collidable floor sections from each full interval envelope. The 0.003-stud tolerance covers serialized float placement and terrain seams. Signed margins are horizontal separating-axis distances or penetration at the witness pose. Positive distances are conservative and capped at 1 stud. Margins within the numeric tolerance are treated as contact and should not be interpreted as usable physical room.
- Walk support uses the zero-grade envelope. Vehicle support uses the −0.25 foundation and treats the serialized crossing pieces reaching up to Y=0 as intended floor transitions. The swept headroom extends to the upper end of that elevation range on those tests. The baseline checks their grade profiles. No approved braking distance, approach speed, chassis overhang, ride-height or wheel step/grade threshold was available. The fixture proves centered envelope geometry and reserved-state bypasses under the modeled occupancy, without certifying suspension, navigation or rollout dynamics. The loaded stock return witnesses clearance in reverse along the path and does not require an in-place turn at a contact interface.

## Accepted-scene result

The [keyed report](artifacts/accepted.json) is a diagnostic failure on the unchanged scene. It covers 939 cases, with 877 clear results and 62 blocked results. Fifty blocks are expected scenario controls. The twelve unexpected blocks are the six S loaded-stock approaches and their returns. The walking and vehicle cases, 72 nominal P/L edge cases, one-link loss and both-link negative connectivity controls complete with their expected results. The smallest signed nominal-edge result is −0.000697 stud, within the 0.003-stud contact tolerance.

### S stock stop

At the serialized S stop, the modeled load reaches local i=128 with its center at `(r,i)=(-39.5,126)`. The near face of the collidable `Fences.FieldRail-4` is at about i=126.55. The indicated stop is outside the rail for a point probe. The centered loaded footprint overlaps the rail by about **1.450 studs**. The rail is specified at i=126.7 in [placement.json](../../world/six-farm-graybox/placement.json:35), with 0.30-stud thickness in [plots.luau](../../tools/build/six-farm-graybox/plots.luau:206). The coordinates below are the body-center witnesses on the modeled grade Y=0 and apply to both directions.

| Plot | World X, Z | Signed margin (studs) |
| --- | --- | ---: |
| 1 Birch | −250.5, −302.5 | −1.450012 |
| 2 Bramble | −270.5, 27.5 | −1.449982 |
| 3 Pine | −250.5, 349.5 | −1.450012 |
| 4 Aspen | 250.5, −357.5 | −1.450012 |
| 5 Stone | 270.5, −27.5 | −1.449982 |
| 6 Willow | 250.5, 310.5 | −1.450012 |

Use `plots.<name>.loadedStock.workers:12:outward` and `workers:12:return` in the accepted report. The 0.55-stud nominal forward space at S is derived from actual collision. Any centered symmetric load extending past that space has an overlap along the same route. Whether planned workers steer their center to that mark or use it as a handoff interface remains an open contract. A minimal center-stop correction for the modeled body is to move the center upstream by about 1.45 studs plus the required operating margin. The separate `proposedSStop` sweeps test i=124.5, 1.5 studs upstream, and leave about +0.050 studs on every plot in both directions. Keep a distinct handoff target if the mark is used as a face contact. The original trajectories and their acceptance criteria remain in the report.

### Willow and obstruction control

Willow P has 11.84314575 studs of straight after its exit trim before the next C bend. The test sweeps that straight and the bend. The nominal 0.135-stud centered freight allowance at R5 is a plan calculation. The four fillets per bay have actual-scene envelope results and pivots in the report; the horizontal clearance calculation caps at +1 stud and does not measure steering tolerance.

The [seeded report](artifacts/seeded.json) uses one collidable in-memory Part with exact center `(103.25,2.75,448)` and size `(.0625,6,.125)`. The real comparator identifies `COA53SeedWillowParkingMerge` on the departure diagonal at body center X=103.683209, Z=446.816791 and signed margin −1.535961 studs. The command exits 1. Its clean, occupied-bypass and recovered sweeps on the same accepted scene clear. The independent nominal-edge and path fixtures also exercise a thin off-center blocker between poses, a corner during rotation, a support gap and a wedge section.

The offline Willow gate-mouth sweeps clear outward and on immediate return. The historical Iris 0101-1648 run observed root `(124.191,7.380,352.183)` after navigation at the outward gate, settled at `(124.210,1.867,352.050)`, then reached `(124.210,1.867,350.183)` with steering before crossing back. These are transient observations from the prior Studio session. Reproducing the event would require the pinned scene, natural Play join, the Willow far-landing default navigation target `(124.5,350)`, and grounded, height, steering and return observations. No engine reproduction or device run was done in COA-53.

## Validation and reproduction

Use the repository root. Node 24.14.1 and npm 11.11.0 resolve from the requested NVM directory. Rokit provides Lune 0.11.2, Rojo 7.8.1 and Wally 0.3.2 from `~/.rokit/bin`. The verified executables and checkout are owned by coal. Python is 3.10.12. There is no external Python dependency.

```sh
export PATH="$HOME/.nvm/versions/node/v24.14.1/bin:$HOME/.rokit/bin:$PATH"
dir=tests/integration/graybox-route-sweeps
python3 -B "$dir/geometry_test.py"
python3 -B "$dir/recovery_test.py"
npm test
npm run build
npm run test:place
sh tools/build/six-farm-graybox/build.sh
lune run tests/six-farm-graybox/check.luau
lune run tests/six-farm-graybox/production.luau "$(git rev-parse HEAD)"
lune run tools/build/test-place-audit.luau dist/raw/grow-a-farm.rbxl dist/coa53-audit-repro "$(git rev-parse HEAD)"
lune run tools/build/test-mixed-geometry.luau dist/grow-a-farm.rbxl dist/coa53-mixed-repro "$(git rev-parse HEAD)"
lune run "$dir/isolation.luau"
sha256sum dist/raw/grow-a-farm.rbxl dist/grow-a-farm.rbxl dist/six-farm-graybox.rbxl
python3 -B "$dir/run.py" accepted dist/coa53-accepted-repro.json
python3 -B "$dir/run.py" seeded dist/coa53-seeded-repro.json
```

Use unused `dist/` folders for the two standalone production regressions. Reports require a fresh JSON path in this task's artifact directory or a fresh `dist/coa53-*.json` path. The two report commands return 1 for a reported obstruction and 2 for a harness or input error. Reproduction is verified by the output case keys and named witnesses, not by exit 1 in isolation.

The [initial RED](artifacts/focused-red.log) exited 1 before the comparator existed. All four focused geometry checks pass after implementation. During development, the optional place-audit regression first exited 1 because required arguments were missing. It passed with the raw place, a fresh ignored output directory and revision. Extraction initially used Luau member access for the named Terrain folder and failed. Explicit child lookup fixed it. The first complete route runs exposed the angled freight arrow near the S-bend, an interior graph intersection and the coincident Bramble/Stone fork contacts. The harness now identifies the actual nearest directed lane pose, splits at line crossings and skips empty loop ranges for direct crossings. The final runs distinguish harness failures from reported geometry.

The [final validation log](artifacts/final-validation.log) records all commands and exits. The npm checks ran in order, with architecture lint and all 11 unit tests passing. Rojo assembly, the fresh apply, final production place checks, the graybox build and its ten rejection controls, and the production audit/mixed geometry regressions all exited 0. The [fresh production apply report](artifacts/fresh-apply.json) was republished by `npm run build` with result `no_candidates` and all six guard validations passing. Both wheat artifacts match `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`. The graybox matches `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43`. The [standalone isolation check](../../tests/integration/graybox-route-sweeps/isolation.luau) reopens all three exact byte streams. It finds 64 source containers in each wheat place and zero in the graybox, with no sweep content. Both reported sweep runs reproduce byte for byte on the same inputs.

## Independent review corrections

The first native architecture review returned FAIL on four actionable findings. The [recovery RED](artifacts/recovery-red.log) confirmed the original clean → blocked → recovery sequence called the comparator twice instead of three times. Recovery of a queue, exit and retry admission now bypasses both the geometry result and floor-support caches. Reports count comparator executions for each phase. All 30 plot recovery phases and all four motions in the seeded recovery reran the comparator. The focused recovery test observes real comparator calls and matches clear → blocked → clear. Ordinary repeated geometry still uses the cache.

The exact Willow obstruction descriptor now lives once in the scenario. The extractor accepts an optional Part specification and constructs it in memory. Vehicle crossing kinds and permitted Y bounds now live in the route suite, which supplies the transition predicate to the generic geometry comparator. The output guard rejects existing files, unchecked locations and aliases before scene extraction. The writer uses exclusive creation. Validation exercises a symlink to the graybox, the production path and an existing report and requires exit 2 for all three before rechecking the exact place bytes.

## Performance and handoff

The harness is offline and has no mounted runtime cost on budget phones or tablets. Spatial indexing and 12-stud straight chunks route comparisons to nearby solids. Compared with sampling only fixed poses, the convex sweeps use more offline CPU and cover obstacles between poses. A full 3D swept collision solver could model pitch, vehicle contact and terrain response at higher complexity and would still need engine and physical-device confirmation. This suite does not measure the Roblox client, server, replication, streamed transitions, rendering, sustained phone thermals, touch control or actual traffic. Mobile and engine qualification remain separate. Later measurements need a physical budget Android phone and a tablet with representative scene density, streaming, steering and movement conditions under architecture §§6–8.

No geometry correction, Studio session or release action was performed. The S stop contract and any geometry/mark correction remain an owner decision. The required independent §9 review and fresh conclusion must be routed by native Stop on these exact bytes. This record is the implementation handoff and makes no gate claim.
