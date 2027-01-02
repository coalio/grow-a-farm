> Archived project copy. Local references are omitted; the original revision and scope are historical.

# COA-27 · A spring and a hayloft

**Choose A, Clover & Clay.** At the plaza, look for water falling between two pale stone rims. At the farm, follow the gap in the fence to two cream X braces. Both reads survive the loss of colour, flower beds and fine paving lines.

[Open the direction sheet](countryside-1048.png) · [Self-contained SVG](countryside-1048.svg) · [Compact views, 1:1](compact-1048.png) · [Grayscale check](values-1048.png)

Left: A. Right: B. Plaza above farm; these are separate locations, not a proposed site plan. The small figure is a scale cue, not a spawn or character design.

## What to carry into COA-28

1. **Landmark first.** Give the limestone rim `#FFF0C8` a continuous dark teal return `#175863` around opaque water `#21A6B4`. Keep the paired broad spills and low, flared pedestal recognizable when still. Save that blue for the fountain. On the barn, use the same cream for the bent roof edge and X braces over recessed rust doors `#923C29`. Hold the wall at oxide `#CE5036` and the lower roof at blue slate `#314E56`. Do not repeat the crosses on every fence.
2. **Route second.** Use buff stone `#E2CCA5` with quiet joints at the plaza and sunlit earth `#F1D699` edged in olive `#749747` at the farm. Keep both diagonal approaches continuous. Let honey timber `#8E5733` posts end in pairs at openings. Benches face inward off the approaches; hay belongs on a side apron, not in the gate. The lane alone has little value separation from grass, so keep the edging, opening and visible door together. Do not depend on red versus green for direction.
3. **Woodland last.** Use an open meadow `#9CC968` against masses of leaf `#558F48` and deep green `#346A48`. This is a softer proposal, not a change to the current Grass part (`#70B84A`, rounded from `world/Field.model.json:5–14`). Alternate a pair of round crowns with a lower bush or an open interval. Keep tall trees behind the action and out of the gap between the player, gate and doors. Near side: low rocks or shrubs; thicken the rear in staggered groups, not evenly spaced walls. Aim for the A framing below, not a fixed number of trees per plot.

**Reject B, Slate & Fir, as the default.** The copper point is easy to find, and close firs frame a strong boundary. But the spire reads like another roof, thin jets do most of the work, and the repeated peaks make the roof harder to isolate. The door braces lose separation from the ochre timber. Keep pointed silhouettes for distant accents only, away from landmarks.

## Drawing checks · 0101-1048 / r3

- The 1720 × 2200 sheet holds four 800 × 600 views and four 480 × 270 views. Both sets use flat opaque faces without cast shadows, textures, lighting effects, particles or animation. The small set also drops paving seams, glints, flowers and ground marks. This is a **low-quality art proxy**, not an engine graphics setting. The 960 × 540 colour proof joins the four small crops unchanged; its grayscale twin removes hue.
- Zoom source: `src/client/main.client.ts:3–7` → `src/client/controllers/camera/isometric-camera.ts:5–21,38–54` at `a8e44170a113209b171bf9a671cce4633a3fd189`. The drawing follows the requested orthographic branch: 45° heading, 35.26° down, diagonal 64. Grid slopes ≈ ±0.577; ten SVG units per projected unit, scaled by `hypot(width,height)/640`. That gives 15.625 and 8.605 px per projected unit respectively. No per-landmark enlargement. The camera can fall back to perspective; that branch, live framing and occlusion remain unverified. No building dimensions, clearances or world scale are fixed here.
- Inspected the full sheet, native scene crops and no-hue proof. Corrected misplaced paving over seats and the visitor, ground marks crossing firs, and the hay spur reading as a through route. The two rims, open gate and both door Xs remain distinct at 480 × 270. B still shows water and a timber barn, but its V brace is weaker. Flat sRGB relative-luminance contrast `(lighter + .05)/(darker + .05)`: A rim/return 7.10:1; brace/door 6.40:1 vs B `#E7AD61`/`#955631` 2.89:1; A lane/meadow 1.35:1. These are illustration swatches, not UI or in-engine scores.

| Visible leaf fills, share of frame | A plaza | B plaza | A farm | B farm |
|---|---:|---:|---:|---:|
| 800 × 600 | 20.52% | 25.70% | 26.93% | 44.64% |
| 480 × 270 | 15.31% | 24.36% | 22.66% | 40.01% |

Exact RGB matches to `crown` + `oak` leaf facets or `tier` + `scrub` in each rendered scene, divided by all viewport pixels. Excludes lawn, trunks and blended edges. This measures picture density, not canopy area, geometry count or cost. All 196 local SVG references resolve. Re-render with resvg_py 0.5.0 matched the PNG byte for byte; compact and Pillow L proof pixels matched their sources.

## Limits and review

[Task](../summary.md) · Source index · Revised direction §§ Town Plaza, Server map, Individual farm layout. Original studies from text; neither missing drawing was used. Follow `AGENTS.md:44` and `ARCHITECTURE.md` §§ 5–9. **Runtime impact: none.** External visual documents only; nothing enters the place, asset catalog, build, UI or simulation.

For later kit review, prefer reusable opaque low-poly crowns, a common rail/post and stone profile, and built-in materials over transparent leaf cards or unique textures. Sacrifice glints and small dressing before silhouettes. Keep cosmetic pieces separate from interaction and collision. Recheck the still fountain, both projections, shared sight lines and maximum-density routes at graybox before final art. Water motion/sound, actual quality scaling, performance, Studio and device validation are not covered. the project lead owns independent acceptance; no implementation, reviewer hook or release gate is claimed.
