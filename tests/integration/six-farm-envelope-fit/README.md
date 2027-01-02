# Six-farm envelope fit

Run from the repository root with the pinned Lune and Rojo tools.

```sh
sh tools/build/six-farm-graybox/build.sh
lune run tests/six-farm-graybox/check.luau
lune run tests/integration/six-farm-envelope-fit/check.luau --controls
lune run tests/integration/six-farm-envelope-fit/check.luau
```

The fixture verifies the corrected graybox and the accepted placement file before deserializing. The full check exits 0 after verifying the 36×36 starter footprint on each farm and all 18 plot and tier combinations. Each `ACCESS` row reports checked volumes, active contacts and arrival and return connectivity. Inactive ports remain reachable at the perimeter.

Run `--cap-red` to see the independent Willow failure with exit 1. It shifts `FieldPost-1` by 0.25 stud toward F, entering 0.09 stud along its edge while the centerline stays clear. The `--controls` command expects this rejection and exits 0. Pass `--fit <graybox.rbxl>` to select the scene explicitly. The old graybox and any other mismatched scene exit 1 at the pin before geometry or overlay work.

The fixture tests complete travel rectangles, round joins, passing areas, aprons and core access strips as 10-stud prisms. Its graph checks reversible geometric connections from G and L and excludes closed D. Open face contact and closed exclusions use the existing 0.001-stud serialization tolerance. The terrain check samples the serialized grade at intervals up to one stud on each strip axis, plus radial samples at joins. Engine collision, avatars, queues, traffic, camera and device performance require separate observation.

## Serialized placement regression

Retain a copy of the original accepted graybox to compare it with a corrected rebuild.

```sh
python3 -B tests/six-farm-graybox/field-cap-chunks.py dist/coa41-0101-1852/six-farm-graybox-before.rbxl dist/six-farm-graybox.rbxl
lune run tests/six-farm-graybox/field-cap-delta.luau dist/coa41-0101-1852/six-farm-graybox-before.rbxl dist/six-farm-graybox.rbxl
```

The first check uses Ubuntu's system liblz4 to compare the pinned Rojo binary chunks, including properties outside Lune's reflection. The second reopens both places and binds the changed positions to the 36 named caps and the correct bank rotations. It also checks their clearance from the seed and both rail heights at every joint.

## Private COA-50 model

```sh
lune run tests/integration/six-farm-envelope-fit/check.luau --overlay
```

The command writes and reopens `dist/coa41-six-farm-envelope-fit-0101-1852-full.rbxm` after all six plots pass in every tier and the edge-only control rejects. When the operator allocates a COA-50 session, insert it at its serialized world transforms into a disposable copy of the corrected graybox. The `GrayboxSha256` and `PlacementSha256` root attributes identify the matching inputs.

The root `COA41EnvelopeFitOverlay` contains six models with their `PlotId`, `PlotFrame` and `StarterCapOverlaps` attributes. `Occupied` contains 114 opaque full-height volumes. Wheat includes the split seed cover and expansion with the collar, F, notch and S cut respected. `Interactions` shows 126 translucent volumes above the contact aprons. Every volume is anchored with collision, touch, query and shadows disabled. All six overlap annotations are zero.

Use the full model to inspect mill and fence occlusion toward F on the west bank and livestock and workshop occlusion over the spine on the east bank. Hide the interaction groups for ordinary occlusion checks, or show one plot at a time to reduce overdraw.

[Current task record](../../../.dev/six-farm-envelope-fit/summary.md) · [Historical 1801 evidence](../../../.dev/six-farm-envelope-fit/summary-0101-1801.md)
