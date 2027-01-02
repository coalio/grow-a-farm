# COA-31 · Graybox the full road network and six clearings

**Done** · [Task index](../README.md)

Parent: [COA-13](../server-map-blockout/summary.md)

On `develop`: [PR #10](https://github.com/coalio/grow-a-farm/pull/10) · [33f84db8](https://github.com/coalio/grow-a-farm/commit/33f84db8168ae3642feb3f654ecf15dc8e6c45d4).

## Objective and scope

Build an independent six-farm primitive scene without changing production wheat.

## Decisions and verified results

The original scene rebuilt as `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43`. Serialized controls passed. Earlier default-camera play proved six entries and returns only. Independent review passed; parent reporting was interrupted. Project acceptance was recorded separately.

## Files and evidence

[Evidence inventory](artifacts/README.md)

## Limits and next action

Use the corrected COA-41 scene for new fit work. Keep the original revision for COA-53 comparisons. No timed or player-camera pass.

---

## Historical implementation notes

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

Build an isolated inert Rojo place for the signed fountain-to-gate survey and its circulation. The controller admitted the native Ubuntu 22.04 worktree before intake. Baseline HEAD is `a8e44170a113209b171bf9a671cce4633a3fd189` on `feat/six-farm-graybox` with COA-4, corrected COA-5 and COA-6 inherited from the controller. No COA-9 input.

## Scope and inputs

The approved dimension and circulation trios match the signed 1341 and 1417 review pins. The [input manifest](artifacts/inputs.sha256) also binds the brief, checklist, written source index, handoffs and three inherited patch references. The [verification log](artifacts/input-check.log) records 16 input files, sizes and exit 0. The SVG graph supplies raw X/Z world path commands, gate transforms, local paths and reserve rectangles. The schedule supplies stud widths, heights, analytical frames, roles and tolerances. No pixel scaling enters the build.

The controller owns private Amber coordination, inventories, protected snapshots, markers and release evidence. The native delta consists of this record and its text evidence, the review project, source placement data, offline builder and focused tests.

## Implementation and choices

- [six-farm-graybox.project.json](../../six-farm-graybox.project.json) mounts the standalone generated model and streams Workspace with the default project’s lighting values. [The builder](../../tools/build/six-farm-graybox/build.sh) uses Python standard library, pinned Lune and pinned Rojo. Its intermediate model and final review place are under ignored `dist/`.
- [placement.json](../../world/six-farm-graybox/placement.json) keeps the signed West/East turns, the four analytical loop paths, separate player/worker/buyer paths, bay approach shapes and all stable site contacts. [The guide](../../world/six-farm-graybox/README.md) explains six trips and consumer lookups.
- [grade.py](../../tools/build/six-farm-graybox/grade.py) offsets the surveyed circular paths, partitions the surface at region vertices and intersections, and merges spans where the selected plane is unchanged. [surfaces.luau](../../tools/build/six-farm-graybox/surfaces.luau) emits the physical colliders. Walk grade is Y=0. The active road openings expose the Y=−0.25 foundation. Full-width crossing tables interrupt the curbs, and 3-stud ramps tie the tables to the road. The same grade partition handles the P/L throat unions, recess, sills and outer berm. Each curb is a 0.5-wide shoulder above the lane. It sits 0.10 above adjacent finished grade. This curb rise is a graybox choice outside the travel widths. The six gate and four cross-link tables sit at finished grade.
- Source curves stay analytical. Rendered native collision and pavement edges use circular tangent/inscribed facets, with target edge deviation at most 0.08 stud on an individual ribbon curve and tiny tessellation slivers below 0.001 stud culled. The adjacent concentric widths are represented to this tolerance. The offline samples test inside both nominal edges. Continuous engine contacts and traversal remain an engine check.
- [plots.luau](../../tools/build/six-farm-graybox/plots.luau) instantiates the same keyed template in six proper frames. The collidable opening-day barn, stand, fences and rail caps leave the signed access strips. There are flat reserved cores and flat starter soil, with no live crops or state. D is a marked exclusion beside the visible through route to F. The six public approaches and the two full sidewalk circuits stay separate from the marked buyer and stock routes except the prescribed visits and yields.
- [circulation.luau](../../tools/build/six-farm-graybox/circulation.luau), [model.luau](../../tools/build/six-farm-graybox/model.luau) and [the landscape placement](../../tools/build/six-farm-graybox/forest.py) supply two-way signs, stops, slots, the water-facing S1s, one review start, forest stand-ins and the perimeter. The trees use a deterministic spaced pattern within clumps and clear the six-stud low glade edge. Tree positions are proxies picked outside the paved/marked corridors and sight clearance.

## Offline observations and engine assumptions

The bounds, grade, transforms, inert primitive geometry, sign text and mark positions are inspectable in the serialized place. The geometry suite checks the entire I/O and C/T loops at independent analytical stations, links/crossings/landings, grade, perimeter and woodland clearances, the fountain and all starts, all six public and service assemblies, buyer direction, both pull-throughs and marked holds, F and D separation, and startup/test isolation. It reconstructs route graphs from serialized markings and tests return reachability and role separation. Ten controls mutate and reopen place bytes before checking rejection, including visibility regressions and a collider at the nominal bay edge. Tests query block, wedge and upright-cylinder collision geometry mathematically. These are offline observations, not engine observations.

Human wayfinding, sign sightlines and font rendering, static contacts and ramp traversal under Roblox physics, delayed streaming and actual turning/sill reach remain unverified. COA-32/41/48/50/53 own their separate field, movement, spawning and view follow-ups. Studio, hardware, gameplay and performance measurement were outside this turn.

## Content cost and alternatives

Emitted primitives are anchored with shadows and touch disabled. Floor, underfill and woods are grouped in approximately 125-stud partitions; plot instances and labels are spatially local. No user code runs on client or server. There are no polling loops, touch callbacks, moving traffic, custom assets or replication events. Engine work still grows with visible primitive parts and active collision, plus the number of labels in view. The busiest views are likely the dense farm junctions and return curves. Disk bytes and node counts quantify payload shape only. Streaming behavior, draw calls, p95 frame time and peak memory on a budget phone or tablet are unmeasured.

The initial topology used four wedges per general cell and separate pavement. Using one rectangular core with up to two wedge ends for ordinary spans and exposing the base as the lane floor cut the observed wedge count from 17,680 to 6,056 before landscape. The tangent join revision emits 5,811 wedges and 3,682 planar cells. Larger straight proxies would cut shape count further but lose the smooth transitions or narrow the surveyed side clearance. Roblox Terrain’s voxel scale would trade primitive count for grade fidelity and cannot represent this 0.25-stud step and flush tables in the same exact way. A later spatial mesh bake can reduce visible part count, paired with separately verified colliders, but requires authored asset handling and can worsen culling and memory if chunks are too large. The review place uses built-in primitives. Prefer the current inspectable primitives for an inert review. When hardware is allocated, measure cold join, both curve runs, a busy gate view and repeat walks at matched settings. Record visible parts, engine render and physics time, frame p95/p99 and memory on the documented phone and tablet before selecting a later content representation.

## Validation and reproducibility

The [current validation log](artifacts/09-bay-validation.log) records the build, repeatability, regression and reopen commands for the current bytes. The [floor label validation log](artifacts/08-floor-labels-validation.log) and [sign-fix validation log](artifacts/07-signs-validation.log) record the intermediate corrections. The [initial validation log](artifacts/final-validation.log) records the earlier build and syntax checks. Python 3.10.12, Lune 0.11.2, Rojo 7.8.1, Node 24.14.1 and npm 11.11.0 were used. `sh -n`, Python AST parsing, JSON decoding and `git --no-optional-locks diff --check` exited 0. Lune compiled and executed the scoped Luau files in the review build and suite. The inherited ESLint and dependency-cruiser checks ran through `npm test`.

| Artifact | Bytes | SHA-256 |
|---|---:|---|
| `dist/six-farm-graybox.rbxl` | 242977 | `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43` |
| `dist/raw/grow-a-farm.rbxl` | 108028 | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| `dist/grow-a-farm.rbxl` | 108028 | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| `dist/place-audit.json` | 1319 | `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f` |

- `sh tools/build/six-farm-graybox/build.sh` exited 0 twice on the final inputs. SHA-256 comparisons of the corrected rebuilds and their intermediate model, planar-surface table and forest placements exited 0. The review SHA-256 before sign fixes was `b0f9238bb6a9bff58ca30d13ab713cba24b4705274235a36e35bfa21af356ac9`. The intermediate sign and floor-label fixes were `34785669b3992618a4d94df90d703c2d2d1f67782cc7177bf08c505477b49607` and `a3458f13451d996bd98c89bb379d2bd4c4f25b41353c5039772b7338eb9fa9cb` respectively.
- `lune run tests/six-farm-graybox/check.luau` exited 0 on final serialized bytes. It reopened the review file and rejected ten separately reserialized negative controls. The output counted 5,814 Parts, 5,811 WedgeParts, one SpawnLocation, 210 models and 142 each SurfaceGuis/TextLabels. The bake emitted 3,682 planar cells and 927 forest proxies. The place contains zero authored scripts.
- `npm test` → `npm run build` → `npm run test:place` ran in order and each exited 0. Eleven Lunit cases passed. The build reported `no_candidates` with zero candidates. The apply step verified a new report inode and exact raw/final provenance. The previous production report was absent before the initial build, and the corrected review pass regenerated the same production report bytes at a new inode. The raw and final files have separate inodes and the same bytes. All six report validation flags passed. `lune run tests/six-farm-graybox/production.luau a8e44170a113209b171bf9a671cce4633a3fd189` exited 0 after reopening both production files and independently checking mount isolation, digest, manifest and asset catalog identities. It ran again after each visibility fix and the repeated production builds. [Initial production log](artifacts/production.log) · [Apply report copy](artifacts/production-apply.json).
- [Source and evidence digests](artifacts/deliverables.sha256) bind the new files in scope to the logs. The production audit itself records the HEAD revision. The task uses the controller’s protected session delta to bind the inherited baseline and exact addition.

### Test-driven checks and corrections

| Slice | Expected failure on earlier serialized bytes | Passing check and correction |
|---|---|---|
| 01 | Empty Rojo mount reopened successfully and failed the single-start assertion. [RED](artifacts/01-red.log) | Added the review start, plinth, slots and S1 transforms. Used Lune’s `FontFace` value and read position through `CFrame.Position` after serialization errors. [GREEN](artifacts/01-green.log) |
| 02 | The slot had no floor. [RED](artifacts/02-red.log) | Generated the slab and road channels, checked grade, four N/S tables and a gate ramp. [GREEN](artifacts/02-green.log) |
| 03 | The earlier place lacked the plot models. [RED](artifacts/03-red.log) | Applied the signed common template, keyed and signed the six farms and placed transfer/hold marks. Reduced wedge counts and repeated the focused checks. [GREEN](artifacts/03-green.log) · [Refactor](artifacts/03-refactor.log) |
| 04 | The earlier place had no signed N/S controls after passing the loop and public approach probes. [RED](artifacts/04-red.log) | Added N/S controls and wayfinding, forest and perimeter. [GREEN](artifacts/04-green.log) |
| 05 | The earlier place lacked the P/L landing labels. [RED](artifacts/05-red.log) | Rebuilt with labels and yield shapes, then tested role widths, stationary footprints, hold clearance, fillets, site ports and the Willow gap. A probe initially tested on the HQ wall’s contact plane. Offsetting the traversal sample 0.008 stud from a flat end preserved the exact port test and placed the probe outside the wall. [Contact probe](artifacts/05-contact-probe.log) · [GREEN](artifacts/05-green.log) |
| 06 | The initial F negative moved the post in world Z rather than Willow’s inward axis. The first curb sample sat inside the Aspen bay union. [Axis log](artifacts/06-control-axis.log) · [Curb log](artifacts/06-curb-probe.log) | Moved the post along Willow’s world X and tested an uninterrupted curb station. Mutations for reversed S1, removed table surface, F intrusion and a runtime Script were all rejected after reserialization. [Controls](artifacts/06-controls.log) · [Final bytes](artifacts/final-validation.log) |

An initial `lune run /dev/stdin` probe failed because Lune resolves file paths. The empty model control then ran from a temporary script under ignored `dist/`. The two temporary local inspection scripts were removed after use. The early SVG extraction matched one non-rectangle ID during rectangle collection. Filtering by XML element class let the saved graph supply the intended rectangle rows. The first status probe also confirmed the task directory and build outputs were absent at intake, and those scoped directories were created for this task.

## Independent review corrections

The first implementation turn and its reviewer were interrupted by the controller before a verdict. The guarded review31-0101-1534 continuation retained the base and outputs without reapplying anything. The fresh review of the old bytes found two blocking placement issues.

- The right fence and post obscured each two-sided Gate board. The board now sits above the fence at local r=13.8 with its bottom at Y=3 and its nearest edge at r=11.2. This keeps its label faces out of the fence face and post projections and preserves the full gate mouth.
- The Stone and Bramble fork boards overlapped the signed crossing sight triangles. Both now stand beside the straight walking arms at world (X,Z)=s(76,17.7), with 0.30 stud of space outside the seven-stud arm. The tests check tall opaque signage in plan against the 18-stud sight triangles at all six gate crossings and the four car/freight crossings on the north and south links.

The [serialized RED](artifacts/07-signs-red.log) identified both defects before the placements changed. Its initial aggregated diagnostic was clipped, so the same check prints every obstruction before failing with exit 1. The [corrected GREEN](artifacts/07-signs-green.log) passed. It also rejected a gate label lowered into its fence and a fork board restored to the crossing sightline after each mutation was serialized and reopened. The complete [sign-fix validation](artifacts/07-signs-validation.log) repeats the scoped serialized checks, verifies byte-for-byte repeatability and reruns the production sequence. Font legibility and human walking still require an allocated Studio observation.

A second independent review found raised straight-leg chevrons crossing the P hold and L transfer labels, and the raised delivery spur hiding D CLOSED. The test initially selected the first chevron with a repeated name, which was on the diagonal. Checking all six strokes per bay reproduced both overlaps on all six serialized plots. The straight chevrons now sit between their labeled stop centres, and each D label sits above the spur with its existing bounds. Checking the same visibility issue also reproduced the buyer direction chevron overlapping the second queue mark on all six plots. The chevron now sits halfway between the first and second queue marks. No footprint, road shape, station or clear width moved. [Serialized RED and queue reproduction](artifacts/08-floor-labels-red.log) · [Intermediate floor label GREEN](artifacts/08-floor-labels-green.log) · [Repeat builds and all tests at the floor-label revision](artifacts/08-floor-labels-validation.log).

A third independent review found that inscribed round joins let the curb enter the nominal P/L travel bands. It also found the P exit arrow above part of its yield triangle, and duplicate full geometry checks called from the grade probe. The RED checks reproduced the curb loss and the triangle overlap from serialized bytes. Round travel-band joins now use tangent facets with contact normals at both axes and diagonals. The physical suite samples 96 stations at 0.02 stud inside each approved join radius on both banks. The P exit chevron uses the surveyed (r,i)=(95,−19), and the visibility suite checks oriented chevron footprints against all triangle strokes. The grade probe now runs only its own samples. The exit-overlap and nominal-edge collision mutations are rejected after serialization. [Focused RED](artifacts/09-bay-red.log) · [Focused GREEN and controls](artifacts/09-bay-green.log) · [Final repeat and production checks](artifacts/09-bay-validation.log).

During the first continuation handoff, an exploratory assertion expected the 41 new paths inside the protected initially-dirty artifact. Inspection confirmed that the digest and fingerprints matched, its initially-dirty scope was empty, and the 41 new paths came from the separate Stop manifest. One wait used the wrong handle type and immediately failed. Polling the native command session returned the completed GREEN result. Both checks had no repository side effects.

## Handoff

The review place is ready for native Stop routing and independent architecture review of this exact delta. No commit or publication was performed. For a later rollback, remove only the task additions identified by the protected session delta and the ignored review output/intermediate directory. The [operator guide](../../world/six-farm-graybox/README.md) supplies the later six manual walks under the controller’s Studio allocation.
