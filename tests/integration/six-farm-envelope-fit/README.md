# Six-farm envelope fit

Run from the repository root with the pinned Lune and Rojo tools.

```sh
sh tools/build/six-farm-graybox/build.sh
lune run tests/six-farm-graybox/check.luau
lune run tests/integration/six-farm-envelope-fit/check.luau --controls
lune run tests/integration/six-farm-envelope-fit/check.luau
```

The fixture verifies the COA-31 place and placement pins before deserializing. `ACCESS` reports checked geometry, active contacts and arrival/return connectivity for each tier and plot. An inactive port remains reachable at its perimeter. `BLOCKED` reports a violation of the nominal starter footprint and makes the full command exit 1 after all six plots. With the pinned place, expect 36 cap overlaps. The edge-only control uses a separate in-memory mutation of Willow's `FieldPost-1`. `--controls` expects that rejection and exits 0. Run `--cap-red` to see the assertion directly with exit 1.

The offline model covers the complete travel rectangles, round joins, passing areas, aprons and core access strips as 10-stud prisms. Its graph checks reversible geometric connections from G and L, with closed D excluded. Open face contact tolerates 0.001 stud of serialization error. Closed exclusions use the same tolerance on the inclusive boundary. Grade is measured on the serialized terrain at points spaced up to one stud along each sampling axis, with radial samples for joins. The graph and obstacle prisms establish static fit under the recorded occupancy model. Engine collision, avatars, queues, throughput, camera and device performance require separate observation.

## Private COA-50 model

```sh
lune run tests/integration/six-farm-envelope-fit/check.luau --overlay
```

The command writes and reopens `dist/coa41-six-farm-envelope-fit-full.rbxm` after all six full access checks. On the pinned build it then exits 1 for the recorded starter cap overlaps. The `OVERLAY reopened` line identifies the verified output. When an operator allocates a COA-50 session, insert it at its serialized world transform into a disposable copy of the matching graybox. The model's `GrayboxSha256` attribute identifies that copy. Keep the model in that private review workflow.

The root `COA41EnvelopeFitOverlay` contains the six numbered plots. `Occupied` contains opaque full-height volumes derived from the checked envelopes. Wheat includes the split seed cover and expansion, with the collar, F, notch and S cut respected. `Interactions` shows the clear volume over each contact apron in translucent cyan. Hide this group for normal occlusion passes or show one plot at a time when comparing approaches. All parts are anchored with collision, touch, query and shadows disabled. The plot-level `StarterCapOverlaps` attribute carries the source finding.

Use the full models to inspect mill and fence occlusion toward F on the west bank and livestock and workshop occlusion over the spine on the east bank. Reference the task record for the exact affected coordinates, the checked cap offset and limitations.

[Task record](../../../.dev/six-farm-envelope-fit/summary.md)
