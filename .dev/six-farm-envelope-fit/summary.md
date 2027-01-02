# COA-41 · Six-farm envelope fit

> **Checkpoint:** Historical negative baseline. The original scene failed starter-field fit. See the subsequent clearance correction before using this fixture.

## Historical implementation record

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Outcome

The offline envelope and access checks reach every scheduled stop and return on all six plots in the opening, first-core and full scenarios. The pinned COA-31 scene fails the strict 36×36 starter boundary check. Each plot has six collidable caps extending 0.04 stud onto the nominal seed footprint. There are 36 separate overlaps. The suite reports all 36 and exits 1, while the independent cap intrusion control detects an obstruction to the 7-stud F route. The unchanged graybox's own checks and the production wheat regression pass.

This is the monitored Ruby task record for Amber. The frozen scene is the specific blocked input. The recommendation is to authorize a separate correction to the cap placements, rebuild the graybox, review its collision and visual joins and then re-pin and rerun this suite. The current task retains all original dimensions, assets, project bindings and index contents.

## Scope and sources

- Worktree `.`, branch `test/six-farm-envelope-fit`, HEAD `a8e44170a113209b171bf9a671cce4633a3fd189`. Admission came through the existing native controller. A final read-only comparison with the frozen inventory confirmed 196 source paths and 91 inherited dirty paths, including 41 predecessor paths, by path, mode, size and SHA-256. The index was clean. COA-9 was excluded.
- The signed sources are COA-30 `world-stud-schedule/artifacts/dimension-0101-1329.md` §B, COA-40 `facility-reservations/artifacts/fit-0101-1209.md`, the COA-52 circulation summary and the Ruby/common 1742 and 1801 handoffs. The test uses the serialized COA-31 plot folders, attributes, route marks, grade, site proxies, fences, soil and stock markers. The placement contract independently checks the serialized geometry against the stage input.
- Graybox `dist/six-farm-graybox.rbxl`, 242977 bytes, SHA-256 `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43`. Placement SHA-256 `be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793`.
- Raw and final wheat place artifacts each reopened independently at 108028 bytes and SHA-256 `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`. The fresh apply report has SHA-256 `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f`, result `no_candidates` and all six validation statuses passed.

## Interpretation

The tests read nine sites per plot. They check `SiteKey`, proper rotation of the serialized `PlotFrame`, `GrossLocalMin/Max`, Walk and every Stock port with applicable Core points, F/S separation, the seed's collar, all 144 row-major cells and the inverse at their centers and the inclusive corners. The east bank uses the opposite rotation. D is an inclusive 7×7 exclusion, with 2 studs to the F band and 10.5 to the spine. The ordinary graph excludes the delivery spur. The worker graph starts at the L landing and uses the service network only. The Q check uses its published front face and one-way marked customer path, with exit connectivity to G and P.

The opening case occupies HQ, ST and seed cover. Locked site footprints reserve their full parcels and strips, stopping arrivals at the perimeter. First core enables the smaller reserved structures and their straight 6-stud access strips. Full occupancy takes the nine published maximum heights `HQ 26 / ST 11 / MI 32 / BA 20 / WH 6 / LV 16 / DA 17 / OR 19 / WS 21` and uses the gross faces. WH retains the actual 38×38 collar, the whole right notch, F throat, S cut and seed route. The seed planting proxy reserves the marked 7-stud strip and a 7×7 standing square centered on its endpoint. Crop cover volumes represent planned occupied space, with individual crop shapes and motion outside this check. The seed's complete 36×36 footprint remains the independent cap exclusion.

The signed widths are 6 for the ordinary and worker bands, 7 at F and the seed path, 5 for the customer route, 7×7 for ordinary aprons, 8×8 for passing spaces, and 10 vertical clearance. Working assumptions are one 4-wide loaded actor or worker on a band at a time, 3-wide unladen and H≤8. Passing spaces do not provide spare width to two 4-wide loads. Contact endpoints are flush virtual door faces, with an approach stance on the outside. No door swing, protrusion above an apron, scrub, queue spill onto the return, or crop growth into the collar is modeled. The full finite strips, round joins, passing areas, holds and aprons are checked for solid penetration. The connected route graphs verify outward and return paths with the closed D exclusion. Terrain grade uses samples up to one stud apart along each strip axis, radial samples for joins and solid-center floor checks. The inherited grade tests cover the near road/table outside this graph. A 0.001-stud tolerance applies to overlap and closed exclusion classification. Intended face contact is accepted for a flush door and rejected for D.

### Exact per-plot results

Each cell gives **active player / active worker** round trips. Every tier and plot checks 11 reachable player destinations and 11 worker destinations, including the reserved perimeter stops in the early tiers. The separate Q contact is active throughout. Opening, first core and full contain 5, 11 and 19 solids per plot respectively. First core adds 910 grade probes beyond the 19795 base grade probes per plot. G measures 18.000 between post faces. F measures 7.320 between caps, with 0.160 either side of the protected 7.000. The S stop lies 0.550 ahead of the front rail proxy.

| Plot | Opening | First core | Full | Pinned cap overlaps |
|---|---:|---:|---:|---:|
| 1 Birch | 5 / 4 | 11 / 10 | 11 / 11 | 6 |
| 2 Bramble | 5 / 4 | 11 / 10 | 11 / 11 | 6 |
| 3 Pine | 5 / 4 | 11 / 10 | 11 / 11 | 6 |
| 4 Aspen | 5 / 4 | 11 / 10 | 11 / 11 | 6 |
| 5 Stone | 5 / 4 | 11 / 10 | 11 / 11 | 6 |
| 6 Willow | 5 / 4 | 11 / 10 | 11 / 11 | 6 |

The [fit transcript](artifacts/fit.log) contains the exact active and reserved destinations, and local and world bounds for each cap, seed and positive-volume intersection. Each cap overlaps the r boundary by 0.04 stud. On the four corner caps, i overlaps by 0.04 stud as well. The Willow `FieldPost-1` intersection spans r `[-21.54,-21.50]`, i `[148.66,149.34]`, Y `[0,3]`, world X `[273.16,273.84]`, Z `[328.46,328.50]`. This overlap is outside the protected entry band and distinct from the seeded negative.

**Proposed correction for Amber.** In a separately authorized COA-31 placement revision, move the centers of `FieldPost-1/2/5/6` by +0.05 local r and `FieldPost-3/4` by −0.05 local r, leaving their i positions and the rail centerlines. Each proposed cap has 0.01 stud minimum clearance to the 36×36 footprint. The offline counterfactual preserved the collar and rail endpoint engagement, 7.320 cap opening, 7.000 F approach, S and ordinary bands, with no clashes against the checked solid volumes in any tier. Moving caps has a visual join and engine collision risk that requires a new scene check. Keep the production wheat and all six rotations protected during that separate correction.

The deliberate Willow mutation moves `FieldPost-1` by −0.25 local i. It intersects the outer 0.09 stud of the 7-stud F route, at r `[-21.50,-20.86]`, i `[148.41,148.50]`, Y `[0,3]`, world X `[272.91,273.00]`, Z `[328.50,329.14]`. The F centerline remains clear. The error names the cap and the protected route before checking dimensional identity. [Negative control](artifacts/cap-red.log)

## COA-50 output

`lune run tests/integration/six-farm-envelope-fit/check.luau --overlay` writes the private `dist/coa41-six-farm-envelope-fit-full.rbxm` and reopens it. Two initial runs and the post-review rerun produced the same SHA-256 `e1264c0d0a2c4d285da84bb4d436bae5162c74f408bf2f425c87e51894a57406` (2567 bytes). There are 114 opaque occupied volumes and 126 translucent interaction aprons. On the pinned scene the command exits 1 after export for the 36 starter findings. The root carries the source place SHA and each plot carries its overlap count. The [operator guide](../../tests/integration/six-farm-envelope-fit/README.md) gives the manual interpretation and stable object names. [Reopen evidence](artifacts/overlay.log)

## Verification and open limits

- Test-first field slice initially exited 1 without the scene reader and then exited 0 for all six frame, seed, index and D cases. The clearance slice first exited 1 without the fit module, then reached the intended F-cap assertion with exit 1. Final `--controls` exited 0 after checking open and closed faces, headroom, tolerance, diagonal separation and the precise mutation rejection. [Controls](artifacts/controls.log)
- Initial traversal exposed a Lune lookup issue for the terrain folder and a mistaken customer segment index in the private fixture. Explicit child lookup and the actual Q bend resolved both. The initial model round trip exposed Lune's missing direct Part `Position` property. Comparing the serialized `CFrame.Position` resolved it. The independent cap findings persisted through final reruns.
- Focused local Luau compile and whitespace lint passed for 11 fixture files. `sh tools/build/six-farm-graybox/build.sh`, its full serialized suite and both `bay-surfaces` and `sign-clearances` scoped checks exited 0. The final full fixture and `--cap-red` each reproduced exit 1 for their respective documented reasons. All 18 per-plot/tier `ACCESS` rows and 36 overlaps reproduced.
- `npm test` → `npm run build` → `npm run test:place` each exited 0 in order. Dependency-cruiser checked 46 modules and 97 dependencies, ESLint passed and Lunit passed 11 tests. Build verified the fresh apply report and raw/final bytes. The existing production integrity script and the private COA-41 production exclusion check reopened both independently and exited 0. [Build and identity transcript](artifacts/build-verification.log)
- No runtime overhead from the tests-only change. The overlay is a separate inert model outside production mounts. Offline work scales with the six plots, serialized static colliders and the fixed set of route and occupancy shapes. Broad-phase bounds reject distant pairs before oriented tests. If larger scenes make test execution expensive, plot-local spatial buckets can reduce comparisons at the cost of index complexity and boundary cases.
- The private overlay adds up to 240 visible parts in a review session. Hide the 126 translucent interaction prisms for camera checks when possible, or inspect one plot at a time to reduce overdraw on budget phones and tablets. A wireframe-only overlay is lighter but cannot show roof occlusion as reliably as opaque maximum volumes. For eventual content, prefer instances of shared low-poly assets and simple separate collision shapes, then compare to measured per-site batching with the same camera, worst-case occupancy and graphics level. Streaming/culling tradeoffs and sustained phone/tablet timings remain unmeasured.
- The scope has offline clearance, reservations and occupancy only. Studio/engine collision and traversal, steering, contact events, reaping, queue behavior, camera readability, input and device performance remain open. No publication, deployment or operator-side acceptance was performed. Native Stop handles the independent review and conclusion for these exact bytes.

The initial native architecture review required moving Roblox Part creation details out of the common geometry module under §2. The optional exporter now owns its CFrame and Size assignments. Focused lint, the rebuilt graybox and all three inherited checks, the private controls, expected input and cap failures, overlay round trip, and the ordered production regression were rerun after that change. All per-plot findings and access rows matched the earlier output, the overlay hash remained exact, and both wheat pins matched again.
