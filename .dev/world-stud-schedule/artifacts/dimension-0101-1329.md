> Archived project copy. Local references are omitted; the original revision and scope are historical.

# Six walks from the fountain · COA-30 / 0101-1329

[Stud plan · SVG](dimension-0101-1329.svg) · [3600 × 2680 preview](dimension-0101-1329.png) · [Walking calibration](scale-0101-1217.md) · [Accepted reservations r1](../../facility-reservations/artifacts/fit-0101-1209.md) · Fit review · [Interface](README.md)

**Keep the 36-stud seed bed. Challenge the minute, not the clearances.** From slot 3 to Willow’s stand via its barn and seed centre is 982.48 studs, **62.98 s walking alone**. Even the nearest slot leaves only 0.24 s there. Test Willow alongside a middle plot before promising a first sale in minute one. This is an inert blockout proposal for review, not an implementation, traffic specification or traversal pass.

## A · Place the world

Studs, +X east, +Z south, Y up; pairs X,Z unless marked local. Nominal quarter-stud survey lattice; retain analytical curves, diagonal cuts, slot angles and fine fixture offsets without rounding. Y=0 finished grade on a 1,000 × 1,224 slab centred at origin, thickness 4 down. Inside perimeter faces at X=±500 and Z=±612; 2 thick extending outward. Use a 12-high stop behind the tree line. No inherited barriers. Level plaza, soil, aprons, walkways, holds and crossings. Road grade −0.25; lift it to 0 at each zebra over a 3-long ramp on each side of the 7-long table. No lip at walks. Measurements are horizontal. Keep 10 vertical clear above all travel bands.

**Overlay interface.** In A, pixel = (1000+1.9X,1395+1.9Z); `A-world` contains `C I T O`, `N-link S-link`, `plot-1`…`plot-6`. `survey` is the common entrance template. B pixel = (2780+4.1r,1516−4.1i), showing only ±115 along each frontage. C detail = (2365.5+6.5X,2198.5+6.5Z). C in road tables means car, not panel C. Use geometry, not stroke decorations or labels. Site ID `n:code` never changes with tier.

| Key | Bank | I (fork or branch) | C zebra | G | Glade centre | P | L |
|---|---|---|---|---|---|---|---|
| 1 Birch | W | -77.5,-342 | -96,-342 | -124.5,-342 | -254.5,-342 | -118.5,-392 | -384.5,-342 |
| 2 Bramble | W | -97.5,-12 | -116,-12 | -144.5,-12 | -274.5,-12 | -138.5,-62 | -404.5,-12 |
| 3 Pine | W | -77.5,310 | -96,310 | -124.5,310 | -254.5,310 | -118.5,260 | -384.5,310 |
| 4 Aspen | E | 77.5,-318 | 96,-318 | 124.5,-318 | 254.5,-318 | 118.5,-268 | 384.5,-318 |
| 5 Stone | E | 97.5,12 | 116,12 | 144.5,12 | 274.5,12 | 138.5,62 | 404.5,12 |
| 6 Willow | E | 77.5,350 | 96,350 | 124.5,350 | 254.5,350 | 118.5,400 | 384.5,350 |

Let s=−1 on W, +1 on E. Local right r, inward i from G: **(X,Z)=G+s(i,r)**; inverse (r,i)=s(ΔZ,ΔX). Rotate page (r,−i) by s×90°. Barn ahead, mill left. For each gate go from I straight across C to G (47; C at 18.5 from I), never across T. Each clearing has radius 142 about local (0,130), 284 across. Closest rims 2–3: 38.62 apart. Clear all shown extensions even outside the circle: the union of paths, bay bands, landings and paved forecourt r39…92/i−9.5…32. The fitted plots, not the missing sketches, set this scale.

**Terrain.** Leave a 6-wide low edge outside glades. Fill unused gaps and perimeter with forest, varying clumps, not the access geometry. Keep trunk/canopy extents ≥6 off travel edges and ≥12 from merge, yield and crossing centres; clear sight triangles along both legs to 18. Within these cuts use ground cover ≤0.5 high only. Border rise 0→3 in the outermost 18, behind the routes. Forest proxies Ø8–12, H12–18 on 16–22 centres; trees on the sheet indicate density, not individual colliders. Locked plots get removable cover ≤4 high outside reserved strips, not a second fence. Use short F1 returns selectively, not in place of wheat rails. [Kit r2](../../environment-kit/artifacts/kit-0101-1119.md)

### Town Plaza

- Stone R44; fountain (0,0), plinth R7, rim H1.5, paired spills to H4. Ring centre R16, clear width 7, circumference 100.53. Six spawn slots k=0…5 at 16(cos kπ/3, sin kπ/3), ground anchors facing outward. Exit W at 3 or E at 0. Radial walk 7 via s×[(16,0),(52,0),(64,12),(97.5,12)] to W or E fork on I. Signs at (±39,5.6), 4×1.2 H5: name the near gate straight, north/south gates by number up/down. Keep branches free; yield to through walkers at the fork.
- Event and merchant pads 24×12 at (0,−32)/(0,32), H≤8; 6-wide feeders from ring to Z=±26. Community/rank boards 10×2 H6 at (−29,−14)/(29,−14); front apron 10×6 to Z=−7, 6-wide spur along board X to Z=0. Planters 8×2.5 H1.5 at (±29,9.25), lamp bases R0.65 H8 at (±37,±9), small trees R2.7 H8 at (±23,±24), low flower edges inside planters. No vehicles inside I. Keep the 5.5 gap between plinth and ring and unobstructed exits.
- **S1 · wooden benches facing the fountain.** Four 6×2 H3 seats, feet centred at P=(±19,±17) on grade. Use world X,Z on **both banks**; do not apply a plot turn. Local +Z (pale arrow on each seat in A and C) points along **f=(−X,−Z)/√650** toward the water. Local +X follows the 6-stud tangent **t=(f.z,−f.x)**. Place any local (u,v) at P+u·t+v·f, Y up. Keep these seats off the kit’s quarter-turn snap: with +Z down, SVG rotations about P are NW −48.17983°, NE +48.17983°, SW −131.82017°, SE +131.82017°. Use the vectors, not angles modulo 180°.
- **Seat clearance.** Check the whole box P±3t±f, not just its corners. The front midpoint clears the ring’s outer edge by √650−1−19.5 = 4.995 studs. Closest solid: a northern board, 2.295 away; its apron clears by 3.315. Keep these gaps separate from the 7-wide ring and exits and 6-wide feeders and spurs. These arrows mark facing only, not paths.

### Road and sidewalk register

| Loop | Base X b | Corner R | Offset h | Clear | Circuit length |
|---|---|---|---|---|---|
| C | 96 | 36 | 0 | 9 | 2355.60 |
| I | 96 | 36 | -18.5 | 7 | 2239.36 |
| T | 411.5 | 76 | 0 | 10 | 3708.92 |
| O | 411.5 | 76 | 19 | 7 | 3828.30 |

**Exact construction** (centreline, then half-width either side). Build the east run north→south. Use each row’s b, R, h. Let x=b+h, m=12, θ=acos(0.8). Coordinates below use u=Z−m. Use the shorter arcs with common tangent; positive-outward means increasing X.

| Segment | Start → end (X,u) | Construction |
|---|---|---|
| North | (x,−480) → (x,−192) | straight |
| Out | → (b+10+0.8h,−162−0.6h) → (x+20,−132) | centres (b+50,−192),(b−30,−132), radii 50−h,50+h, angle θ each |
| Middle | → (x+20,132) | straight |
| In | → (b+10+0.8h,162+0.6h) → (x,192) | centres (b−30,132),(b+50,192), radii 50+h,50−h |
| South | → (x,456) | straight |

Negate **world** X,Z for the complete west run. At each end join the two sides by quarter-circles R+h about (±(b−R),±468) and straight tangents across Z=±(468+R+h). Road return radii 36/76; walk returns 17.5/95. I parallels the inside of C and O the outside of T throughout, both reversible; each has **10.5 clear verge** edge to edge. Allocate a 0.5 curb immediately beyond each road edge (outside lane), flush breaks across the entire branch/crossing, remainder low grass. No decorative border consumes the clear width.

- From north X=0: clockwise C **4→5→6→3→2→1**, counterclockwise T **1→2→3→6→5→4**. Local frontage C at i=−28.5 toward +r, I −47; T at 287 toward −r, O 306. Gate zebra r=0 width 6; upstream car bar r=−10. Protect 8×8 walker landings centred (0,−38),(0,−19). No vehicles at G or reversal in lane.
- Independent N/S links, X=0, width 7. With north/south sign n=−1/+1, follow Z=n times the stations **485.5 I → 504 C → 524 refuge → 544 T → 563 O**; 77.5 each. Refuge 12×12, inner/outer waiting squares 8×8 centred at absolute Z 494 and 554. Vehicles yield before each stripe (bars at X=12n on C and −12n on T); one lane then wait. Only six gate crossings plus these four. Keep the ends open even when all bays are occupied. Neither O nor the links enter L.
- **Parking P** centreline (r,i) (21,−28.5) → (34,−15.5) → (91.5,−15.5) → (104.5,−28.5), width 8, reference length 94.27. **Loading L** (81,287) → (65,271) → (−65,271) → (−81,287), width 9, 175.25. Priority to through traffic; triangle holds on last legs at (99.5,−23.5) and (−76,282) denote yield, not a safe parking position. Hold the entire vehicle before the diagonal, last 10 of the straight clear. Take the through lane if full. Treat the first and last 16 of each branch measured from its junction as shared road space. Keep merge sightlines open; nearest P rejoin is 13.5 before the return tangent. Check entry only after the gate zebra clears.
- Sizing probes, not vehicle approvals: 4×5.5 car and 4.5×6.5 delivery cart (W×L), H≤6/8. Pave the surveyed polyline with round joins and round throat ends; steer through all four 45° corners on tangent fillets R4/R5. Trim each incident leg by R tan(π/8); decrement per turn from the unrounded route is R(2 tan(π/8)−π/4). From upstream tangent to downstream tangent add **two trims** to the corrected branch. Bounding disk plus R(sec(π/8)−1) needs 3.730/4.365 vs 4/4.5 half-width. This tight paper allowance assumes centred tracking; no moving vehicle test. Reserve merge throats as the union of the two paved bands with round joins. Redesign bays before accepting larger bodies or turning radii.
- Stationary only at (50,−15.5) and (0,271). P landing r45…55/i−9.5…−2.5, L r−10…10/i255…264.5. Extend each to the bay edge by 2 at the same r range (to −11.5 / 266.5). No moving foot route through those strips. No stall count implied.

## B · Repeat one entrance assembly six times

**1 U = 0.5 stud for the entire accepted fit, including heights and extensions.** A 72 U starter becomes 36, not 72. Allow a 3-wide walking body, 4 loaded (including bundles), up to H8; allow a 4-wide worker. Six clear is one loaded user with 1 each side, **not** two loaded users passing. Use alternating traffic: an 8-square turn is for one, or two 3-wide bodies with 2 total spare; two 4-wide loads have no spare, so one waits outside the run until clear. Give way before entry, never trap both inside. Shrinking all U would cut crop pitch, turn space and pad clearances; increasing U adds travel and breaks the 36 reference. Heights are upper bounds including swept extremities, not measured content.

| Code | Core r / i | Gross r / i | H open/core/full | Player | Service |
|---|---|---|---|---|---|
| HQ Barn | -16…16 / 41…70 | -24…24 / 41…84 | 18/18/26 | 0,41 | -24,59 & 24,59 |
| ST Stand | 52…78 / 32…44 | 52…84 / 32…48 | 8/8/11 | 52,40 | 70,48 |
| MI Mill | -81…-57 / 76.5…90.5 | -90…-48 / 72…95 | 0/20/32 | -68,95 | -90,83 |
| BA Bakery | 57…81 / 76.5…90.5 | 48…90 / 72…95 | 0/12/20 | 68,95 | 90,83 |
| WH Wheat | -57.5…-21.5 / 127…163 | -97…-13.5 / 121…185 | 5/5/6 | -21.5,145 | -97,165; S -39.5,126 |
| LV Livestock | 33…79 / 134…169 | 20…97 / 121…185 | 0/9/16 | 20,145 | 97,165 |
| DA Dairy | -56…-34 / 212…226 | -62…-28 / 206…232 | 0/11/17 | -45,206 | -45,232 |
| OR Orchard | -11…11 / 212…226 | -17…17 / 206…232 | 0/12/19 | 0,206 | 0,232 |
| WS Workshop | 34…56 / 212…226 | 28…62 / 206…232 | 0/13/21 | 45,206 | 45,232 |

Use full envelopes even on opening day. Zero height means locked until first core. Keep the keyed port at the gross face; centre a 7×7 apron outwards, middle 6 clear, slide doors inside. Continue a 6-wide straight clear strip from perimeter to each smaller unlocked face; for a port take the orthogonal projection to that core edge. No scrub or door swing there. Exceptions: F/S serve seed, outer WH service serves future beds, ST has separate customer front Q. This includes all 23 apron/landing boxes in `survey`. Least lateral spare for the 6 strip is 1 at ST player and LV worker. The farthest gross corner is 129.074 from the glade centre, inside 142.

### Route keys · reversible except customer and vehicles

| Local path | Ordered r,i vertices · ; starts a new line |
|---|---|
| players | 0,-47 → 0,41 ; 0,30 → 23,30 → 36,43 → 36,91 → 23,104 → -23,104 → -36,91 → -36,43 → -23,30 → 0,30 ; 0,104 → 0,206 ; -45,206 → -45,195 → 45,195 → 45,206 ; -68,95 → -68,104 → 68,104 → 68,95 ; 0,145 → 20,145 ; 33,40 → 52,40 ; 0,10 → 50,10 → 50,-6 ; 50,2 → 57,2 |
| approach | -21.5,145 → 0,145 |
| delivery-spur | -17,145 → -17,136 |
| customer | 57,2 → 72,2 → 72,28.5 → 58,28.5 → 58,10 → 50,10 |
| workers | 0,260 → 0,245 ; -57,245 → 57,245 ; -45,245 → -45,232 ; 0,245 → 0,232 ; 45,245 → 45,232 ; -57,245 → -85,217 → -85,205 → -111,179 → -111,76 → -94,59 → -24,59 ; -111,165 → -97,165 ; -111,83 → -90,83 ; 57,245 → 85,217 → 85,205 → 111,179 → 111,76 → 94,59 → 24,59 ; 111,165 → 97,165 ; 111,83 → 90,83 ; -111,113 → -39.5,113 → -39.5,126 ; 70,59 → 70,48 |
| fence-left | -10,-0 → -38,-0 → -58.5,8.5 → -76.5,26.5 |
| fence-right | 10,-0 → 38,-0 |
| field-rail | -21.2,149 → -21.2,163.3 → -57.8,163.3 → -57.8,126.7 → -21.2,126.7 → -21.2,141 |

- Clear widths: players/workers 6, F approach 7, D spur/customer 5. Use full strips, round joins and flat ends at contacts. G has posts 2×2 centred (±10,0), H4, **18 between faces**. Front fence H3, 0.5 proxy width, no colliding leaves or swinging gates. Soil rails at Y=0.68 and 1.82, section 0.44 high ×0.3 across; reserve H3. Field opening nominal 8, post caps 0.68 wide leave 7.32 (only **0.16 per side** beyond 7). Keep proxies out of that gap; flat F threshold. F is not G.
- Turn squares 8×8 centred on player (±36,82),(±23,104),(0,171),(0,195),(0,30),(0,10),(50,10); service (±85,211),(±111,135),(±94,59),(0,245),(−39.5,113). At Y=(±36,59) **workers yield both ways**. Opposed holds at absolute r24…31 and 40…47, i55.5…62.5 leave 1 off the player strip. Inner box **is** HQ apron. Reserve the receiving side before moving; outbound first, inbound stages farther back. Never count an apron twice. Each rear service bend clears its crop corner by 8/√2−3 = 2.657.
- P → (50,2) → (57,2) → one-way customer line. Queue at (72,7.5/14.5/21.5), spill r59…66/i−1…5, Q=(72,28.5) on the front apron, then exit left. From entry to exit 82, then 16 back to P or 60 to G without requeueing. **Keep (50,10) free:** passing square and exit junction, not overflow. Stop entry when full. Spill and entrance arm leave 2.5 to the exit band. ST side interaction and rear restock are independent. Workers reverse from their own sites to L, never through G or the queue.
- Distinguish perimeter vs actual face: longest shortest G→DA/WS→G **615.54** to perimeter, **627.54** to first unlocked core; L→either HQ side→L **714.82** vs **730.82**. Add twice 6 or 8; full build uses perimeter. These are separate excursions, not omitted mandatory sale legs.

### Wheat: one turn, no surprise deposit

Seed centre (−39.5,145) is right and forward of gross centre (−55.25,153). Retain a 1-wide unplanted collar; grow left/rear first. Keep the whole right recess r−21.5…−13.5 / i121…149 clear, including F throat i141.5…148.5 and the pocket. Cut service r−43…−36 / i121…126 only to S: stop outside rail, no second entrance. At (−17,145) turn forward to D=(−17,136), or pass straight to F. **D is closed** r−20.5…−13.5 / i132.5…139.5. It clears the F band by 2 and spine by 10.5; back out the same way. The shared turn is not a second waiting place.

Rotate the whole fixture about the soil centre: F/path end/D offsets in r,i are (18,0),(39.5,0),(22.5,−9). World offsets on W are (0,−18),(0,−39.5),(9,−22.5); negate both on E. For cell j=0…143, add 3×(j mod 12 −5.5, 5.5−floor(j/12)) locally; map through G. For future inverse tests take local distances from seed centre (u,v); the fixture-equivalent X,Z is (−36+u,−v). Contain on both axes inclusively at ±18, use column u/3+5.5 and row 5.5−v/3 for distance checks. Rotate rows, collisions, cuts, patches, badge/stack offsets and pad together; test delivery **before** reaping. Do not rotate a visible gate alone.

## Six paired walks

**Protocol.** Follow marked paths, not a chord across the woods. Take the shorter ring arc to the chosen exit (16π/3 per slot), the 86.47 arm, then I toward the gate and the 47 crossing. Middle plots need no side run. For the others I length = |Zgate−12s|−60+100θ; the reversed S bends together span 64.3501. Use the same spawn for the reverse trip. No assumption that the game actually assigns the nearest slot.

| Leg | Local vertices (r,i) | Studs / s |
|---|---|---|
| G→HQ | 0,0 → 0,41 | 41.00 / 2.63 |
| HQ→F · left shoulder | 0,41 → 0,30 → -23,30 → -36,43 → -36,91 → -23,104 → 0,104 → 0,145 → -21.5,145 | 204.27 / 13.09 |
| F→A · starter | -21.5,145 → -39.5,145 | 18.00 / 1.15 |
| F→B · deep row at full build | -21.5,145 → -39.5,145 → -53,145 → -53,158.5 | 45.00 / 2.88 |
| F→ST · opposite shoulder | -21.5,145 → 0,145 → 0,104 → 23,104 → 36,91 → 36,43 → 33,40 → 52,40 | 175.13 / 11.23 |
| ST→G | 52,40 → 33,40 → 23,30 → 0,30 → 0,0 | 86.14 / 5.52 |

Return from the crop point to F before walking to ST. A visits the seed centre. B fills all sites to maximum and goes farther inside the same usable bed to cell 13 (−53,158.5), returning on the marked leg. This tests occupied routes without inventing another opening into the future beds. **Same endpoint control:** with the centre used in both tiers, lengths equal A; the deeper target, not a new path around the buildings, adds 54 / 3.46. The outer expansion has no separate playable harvest contract. Until that exists, B is a deep-row check, not a maximum yield sweep.

**Adverse slot per gate · studs / estimated seconds.** To ST includes spawn→G, HQ, crop penetration, back to F and stand interaction face. Reverse ST→G and reverse approach are included in each round. Values computed before rounding.

| Gate · adverse slot | Spawn→G | A to ST | B to ST | ST→spawn | A round | B round |
|---|---|---|---|---|---|---|
| 1 Birch · 0 | 518.09 / 33.21 | 974.48 / 62.47 | 1028.48 / 65.93 | 604.23 / 38.73 | 1578.71 / 101.20 | 1632.71 / 104.66 |
| 2 Bramble · 0 | 183.74 / 11.78 | 640.13 / 41.03 | 694.13 / 44.50 | 269.88 / 17.30 | 910.01 / 58.33 | 964.01 / 61.80 |
| 3 Pine · 0 | 510.09 / 32.70 | 966.48 / 61.95 | 1020.48 / 65.42 | 596.23 / 38.22 | 1562.71 / 100.17 | 1616.71 / 103.64 |
| 4 Aspen · 3 | 518.09 / 33.21 | 974.48 / 62.47 | 1028.48 / 65.93 | 604.23 / 38.73 | 1578.71 / 101.20 | 1632.71 / 104.66 |
| 5 Stone · 3 | 183.74 / 11.78 | 640.13 / 41.03 | 694.13 / 44.50 | 269.88 / 17.30 | 910.01 / 58.33 | 964.01 / 61.80 |
| 6 Willow · 3 | 526.09 / 33.72 | 982.48 / 62.98 | 1036.48 / 66.44 | 612.23 / 39.25 | 1594.71 / 102.23 | 1648.71 / 105.69 |

**Fair comparison · seconds to ST from every slot, A.** B adds 3.46 s to each unrounded A. Per-slot distances follow from the same ring formula. Spare = 60 minus movement; negative means already late.

| Gate | Slot 0 | Slot 1 | Slot 2 | Slot 3 | Slot 4 | Slot 5 | A fast–slow span¹ | B fast–slow span¹ | A spare best / worst |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 62.47 | 61.39 | 60.32 | 59.24 | 60.32 | 61.39 | 62.01–62.73 | 65.45–66.20 | +0.76 / -2.47 |
| 2 | 41.03 | 39.96 | 38.89 | 37.81 | 38.89 | 39.96 | 40.74–41.20 | 44.17–44.68 | +22.19 / +18.97 |
| 3 | 61.95 | 60.88 | 59.81 | 58.73 | 59.81 | 60.88 | 61.50–62.21 | 64.94–65.69 | +1.27 / -1.95 |
| 4 | 59.24 | 60.32 | 61.39 | 62.47 | 61.39 | 60.32 | 62.01–62.73 | 65.45–66.20 | +0.76 / -2.47 |
| 5 | 37.81 | 38.89 | 39.96 | 41.03 | 39.96 | 38.89 | 40.74–41.20 | 44.17–44.68 | +22.19 / +18.97 |
| 6 | 59.76 | 60.83 | 61.91 | 62.98 | 61.91 | 60.83 | 62.52–63.24 | 65.96–66.72 | +0.24 / -2.98 |

¹ Rate sensitivity for that gate’s adverse slot, not a confidence interval. Use **15.60 studs/s** vs measured unloaded 15.5357–15.7145 (37 straight legs). Loaded opposite direction median 15.7148 and short pad entry 14.6235 do not isolate load; no speed bonus. Across 36 assignments A varies 37.81–62.98 s, B 41.27–66.44 s, same spread 392.62 studs / 25.17 s. Slot 3→Willow is worst even at the faster rate (A 62.52 s). These are clear-route estimates using one desktop observer, not manual, mobile or graybox timings.

**First-sale conflict.** The roadmap describes a hypothesis. Stop the arrival clock at ST, not at the sale. The residual must pay for finding the route, turns, people, crossing yield, cashier fee, harvesting, stock handoff, waiting and sale. None is measured as zero. Add the actual delays separately; a 1 s delay consumes 15.6 studs of equivalent travel. From the nearest slot the four end farms leave just 0.24–1.27 s, so spawn pairing alone cannot safely solve it. Do not speed up the avatar or shrink protected space to hide this.

- If cashier hire must precede harvest at ST, route HQ→ST (67.14), reverse ST→F (175.13) instead of HQ→F; return from the harvest to ST as before. **Add 38 / 2.44** before fee time. A separate early ST out-and-back from G instead adds 172.28 / 11.04. Count one policy, not both.
- Optional D out-and-back adds 18 / 1.15 plus deposit time. It may change inventory: do not assume deposited wheat is still carried. The buyer queue is not the owner route. P→entry 15, line 82 and exit→P 16 are separate from buyer waits and transaction time. No demand, worker or economy simulation.
- **Decision point:** retain this fit for review; compare the two end-to-end cases in COA-32. If minute one must be universal, revisit onboarding and the target before locking geography. A second hub would shorten walks but split the common arrival; an extra path crossing a road would need a new yield and clearance review.

## Build boundary and checks

**Do not scale the regression place.** Inspected read-only Ubuntu-22.04 `.` at `a8e44170a113209b171bf9a671cce4633a3fd189`. File:line paths below are relative to that checkout. The linked calibration includes the bound 0807 input, anchor arithmetic and host-local source links. Original sketches unavailable; no distances copied from those or inferred from plate pixels.

- `default.project.json:18–25` mounts `world/Field.model.json:5–82,86–142`: grass ±256, one origin spawn facing −X, collidable wall faces ±128 separate from nonblocking lines. In the inert scene supply **different** floor, spawn anchors and border. No live farming bootstrap, crop tags or rewards. `src/server/domain/farming/farmer.ts:20–42`, `src/server/infrastructure/farm-session.ts:35–57`, `src/server/services/farming/harvest-session.ts:28–39`: server eligibility separately gates |X|,|Z|≤128, |Y|<48 and root Y 0.5…5. Origin reset, travel credit 8, refill 20/s, elapsed cap 0.5. Do not relax or repurpose these for the new scene. Later integration requires server-trusted spawn/reset, bounds, elevation, field assignment and inverse-zone contract together.
- `src/shared/definitions/layout.ts:3–12`, `src/shared/math/grid.ts:13–31`, `src/server/world/farm.ts:6–45`, `src/server/domain/farming/crop-field.ts:25–28,38–52` still use an east opening and explicit world positions. G and F are different. The heading change is a proposal only. Respect `AGENTS.md:44` and `ARCHITECTURE.md:84–94,100–104,229–231`: diagonal world axes, authoritative state, spatially bounded modules and remount by stable key. Group by site, plaza and individual road segment; never persist the whole map to solve streaming.
- **COA-41:** prototype proxies and doors at both tiers, gate shoulders, index order and D boundary. **COA-50:** test the +X,+Y,+Z camera in motion both ways, MI/fence over F on W and LV/WS over the spine on E; test plaza sign occlusion. `src/client/controllers/camera/isometric-camera.ts:5–21,38–54` follows X/Z at Y=3, distance 96, requests orthographic diagonal 64, with viewport-dependent perspective fallback. Not a world radius. **COA-53:** test opposing loads, spill closure, denied crossings, merge recovery, vehicle tolerances and stalled bays. **COA-32:** record manual slot→gate, both field targets, service stops and return at starter/full for all six before final art. Compare the long and middle trips with and without waits. No COA-52 routing, engine results or acceptance implied.

**Static verification.** Recovered the four closed tangent paths and paired offsets from the saved SVG, checked all branch joins, six registrations, two independent refuge links, inbound and exit directions. Compared the saved half-scale template to both approved bank paths and catalogue rectangles. Checked all maximum pairs, 59 finite band strips and 32 round joins against usable gross polygons after cuts, plus landings and holds. Quarter-stud graphs give the stated shortest legs and returns, two player/worker crossings and no public route through a bay. Removing the D spur leaves every ordinary destination connected. All 36 spawn assignments per tier calculated before rounding. Reopened the self-contained SVG and PNG, reproduced render bytes, inspected native details and checked both full sidewalk guides including returns. This measures the drawing only.

**Traceability.** Source index · revised words · [plate 02](../../server-overhead-plan/artifacts/six-farm-0101-1119.md) · plate review · [paired zoning](../../farm-entrance-zoning/artifacts/zoning-0101-1143.md) · zoning review · reservation pins · fit review · [kit record](../../environment-kit/summary.md) · rate handoff. Accepted assets and review cautions retained; author handback records exact output pins.
