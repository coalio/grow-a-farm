# Six-farm graybox operator guide

Build from the repository root with the prepared Rokit tools and Python 3.10 or later.

```sh
sh tools/build/six-farm-graybox/build.sh
lune run tests/six-farm-graybox/check.luau
```

The build writes `dist/six-farm-graybox.rbxl`. See the [native task record](../../.dev/six-farm-graybox/summary.md) for the verified digest and matching production build. Use a disposable local copy of the review place for the allocated Studio session. The one neutral review start is at slot 0. The six floor labels 0–5 identify return points around the fountain.

## Six walks

Start each trip on 0. Keep to the pale green walk around the fountain. For a west farm, walk around the ring to 3 and take the west arm. For an east farm, take the east arm directly from 0. Read the advance board beside the arm for your turn at the fork. Follow the inner sidewalk to the named zebra crossing.

| Farm | Arm | At the sidewalk fork |
|---|---|---|
| 1 Birch | West, slot 3 | Turn north along the inner sidewalk |
| 2 Bramble | West, slot 3 | Continue straight to the zebra |
| 3 Pine | West, slot 3 | Turn south along the inner sidewalk |
| 4 Aspen | East, slot 0 | Turn north along the inner sidewalk |
| 5 Stone | East, slot 0 | Continue straight to the zebra |
| 6 Willow | East, slot 0 | Turn south along the inner sidewalk |

Cross from the near square to the far square and continue through the named gate posts. Turn back at the gate and use the same zebra, sidewalk and arm. For the west trips, follow the fountain ring from 3 back to 0. A return from any other marked slot follows the same rule and finishes on the original numeral. The P and L marks identify the stationary transfer bays. The inner sidewalk is the public way back.

Record the start slot, gate and route, any missed sign, curb lip, gap or obstruction, and the slot reached on return. Check both travel directions at each crossing. The optional wheat-side check follows the barn shoulder to the pale green F approach and back. D is marked closed. No harvest or deposit is needed for a route check.

## Placement interface

[placement.json](placement.json) is the reusable stud input. It contains directed C/T and reversible I/O paths with circular arc parameters, the two arms, gate frames and each plot’s access template. The survey references and their byte identities are in the [native task record](../../.dev/six-farm-graybox/summary.md).

- **COA-41** can find the nine `SiteKey` models beneath each `Plots/<number name>/Sites`. A plot’s `PlotFrame` maps `(r, Y, -i)` to world space. `GrossLocalMin/Max` record r/i bounds in vector X/Z. `Walk`, `WalkCore`, `Stock1`, `Stock2` and their optional `Core` variants are world points. The collision proxies, access markings and F/seed/S positions use the same frame.
- **COA-48** can read `Plaza/Slots/Slot-0` through `Slot-5`. `GroundAnchor` gives Y=0 and each part’s LookVector is outward. `Plaza/ReviewStart` identifies the single review SpawnLocation.
- **COA-53** can use the four analytic paths and local bay bands in the source, `Circulation/N` and `Circulation/S`, and each plot’s `Marks` group. The gold and white marks identify independent crossings, protected waiting positions and merges. Each bay’s + and − mark successive positions for one probe. The two-stud P/L sills are for stationary transfers. The fillets use R4/R5 and the Willow rejoin leaves 11.843 studs between its trim end and the bend.

The static output uses nominal stud dimensions. Roblox primitives facet the circular surfaces. The native tests sample the serialized grade and clear bands and reconstruct the paths from their marks. Readability, continuous avatar traversal, turning and blocked-traffic recovery, streaming and device performance await engine observation.
