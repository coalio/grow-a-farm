> Archived project copy. Local references are omitted; the original revision and scope are historical.

# Six gates, a way back · COA-52

[Marked route graph](circulation-0101-1351.svg) · [Native sheet](circulation-0101-1351.png) · [1329 placement schedule](../../world-stud-schedule/artifacts/dimension-0101-1329.md) · [Base survey](../../world-stud-schedule/artifacts/dimension-0101-1329.svg) · [Placement checklist](README.md)

**Keep the exit free before admitting anyone.** In the separate neutral blockout, place the accepted paths, not the width of the ink. Teal and dashed brown go both ways. Purple and vehicles go one way. Crossings do not connect the foot and vehicle graphs. Within a bay, + and − show successive positions of **one** vehicle, not two spaces.

## A · From any fountain slot and back

World X,Z in studs, +Z south. Follow the ring to slot 3 for W or 0 for E. Take `arm-W` via (−52,0), (−64,−12) to the Bramble fork; `arm-E` takes the opposite points to Stone. Yield to through walkers. Turn north for 1/4, straight across for 2/5, south for 3/6. Follow I, cross only the named zebra, then G. Reverse to the same fork, arm and original slot. No bay, queue, D or outer link is required. The ring also serves event and market; news and ranks return to their own arm. Keep all rides outside I and the R44 plaza. Pale seat arrows point at water, not onward.

| Gate | Along I from fork | I → C stripe → G | C: P entry → rejoin¹ | T: L entry → rejoin¹ |
|---|---:|---|---|---|
| 1 Birch · W | 334.35 | -77.5,-342 → -96,-342 → -124.5,-342 | -96,-363 → -96,-446.5 | -411.5,-423 → -411.5,-261 |
| 2 Bramble · W | 0.00 | -97.5,-12 → -116,-12 → -144.5,-12 | -116,-33 → -116,-116.5 | -431.5,-93 → -431.5,69 |
| 3 Pine · W | 326.35 | -77.5,310 → -96,310 → -124.5,310 | -96,289 → -96,205.5 | -411.5,229 → -411.5,391 |
| 4 Aspen · E | 334.35 | 77.5,-318 → 96,-318 → 124.5,-318 | 96,-297 → 96,-213.5 | 411.5,-237 → 411.5,-399 |
| 5 Stone · E | 0.00 | 97.5,12 → 116,12 → 144.5,12 | 116,33 → 116,116.5 | 431.5,93 → 431.5,-69 |
| 6 Willow · E | 342.35 | 77.5,350 → 96,350 → 124.5,350 | 96,371 → 96,454.5 | 411.5,431 → 411.5,269 |

¹ Last two columns are the lane contacts, in travel order. From the north link C runs **4 → 5 → 6 → 3 → 2 → 1 → north**, T **1 → 2 → 3 → 6 → 5 → 4 → north**. Rejoin downstream and finish the circuit to return, including across the index seam. The two 7-wide sidewalks I and O follow the whole car and freight circuits respectively, including the bends and returns. The clear verge is 10.5 on each.

## B · One template, six proper turns

Use `n:code` in either tier. Local (right r, inward i) → world **G + s(i,r)**, s=−1 W, +1 E. `survey` draws (r,−i); use `plot-1`…`plot-6` as placed. Rotate soil, cells, rails, detection and service together. A dot is the full-size contact; follow the dotted extension to the smaller open face, then retrace. No entry through locked land. Keep 6 clear, one loaded traveler at a time; an 8-square turn is not two loaded stalls.

| ID | Walk from G | Stock from L | Side / access |
|---|---|---|---|
| HQ barn | 0,41 | -24,59 → -16,59; 24,59 → 16,59 | two shoulders, no cut-through |
| ST stand | 52,40 | 70,48 → 70,44 | owner side / rear stock; Q separate |
| MI mill | -68,95 → -68,90.5 | -90,83 → -81,83 | left |
| BA bakery | 68,95 → 68,90.5 | 90,83 → 81,83 | right |
| WH wheat | -21.5,145 → -39.5,145 | -39.5,126; -97,165 | F / S at seed; outer stock only after expansion |
| LV livestock | 20,145 → 33,145 | 97,165 → 79,165 | right |
| DA dairy | -45,206 → -45,212 | -45,232 → -45,226 | rear left |
| OR orchard | 0,206 → 0,212 | 0,232 → 0,226 | rear middle |
| WS workshop | 45,206 → 45,212 | 45,232 → 45,226 | rear right |

| Link | Approach and return | If occupied or closed |
|---|---|---|
| G · `players` | From (0,30) reach HQ or take the two shoulders to i104. ST branches at (33,40); MI/BA at i104. Spine serves WH/LV at i145, rear row at i195. Return via either shoulder. | Defer at the previous free turn or origin. Alternate loads; no waiting across a junction. |
| WH · `approach` | Stay straight at (−17,145) to F, seed and back. Only `delivery-spur` turns toward D (−17,136) and backs out. | Exclude the whole inclusive square r−20.5…−13.5 / i132.5…139.5. It stays 2 off the F band and 10.5 off the spine. If busy, skip D; the turn is not storage. |
| D panel · buyer | P (50,−6) → (50,2) → admit at (57,2) → (72,2) → Q (72,28.5) → (58,28.5) → (58,10) → J (50,10). From J, teal takes 16 back to P or 60 to G. | Three marks at i7.5/14.5/21.5 plus one spill box r59…66 / i−1…5. No waiting at J. If full, stop admission **before** the purple line; stay on teal or skip P. If trading stops, drain forward past Q without serving. Give exiting buyers priority; if J is blocked, hold at Q, then on marks, and freeze entry until clear. |
| E panel · `workers` | L (0,260) ↔ rear i245. Follow left bends to r−111 for WH, S via i113, MI and left HQ. Right r111 serves LV, BA, ST via (70,59) and right HQ. Reverse to L. | Workers never use checkout or the public return. If L is occupied, wait before the dock spur at (0,245) only if the cross-path is free; otherwise stay at source. If a destination is taken, defer at source or retrace to a free turn, keeping the return path clear. |
| Y · both signs | At (±36,59) workers give way to walkers in both directions. Holds at r=±27.5 and ±43.5 on the matching side. **The inner hold is the HQ apron.** | Reserve the far hold and onward route first. If outer is busy, stay inside HQ. If inner is busy, do not take the outer spot needed by outbound stock. Withdraw toward L; use (±94,59) only while not in the way. Clear outbound first, then alternate. |

## Crossings · drivers yield, walkers reserve the far landing

- **Gate in either direction:** use the 8-square landings (0,−38) and (0,−19). C stops centered at r−14.5, before the r−10 bar. If denied, stay on the near landing or retreat to I or G; never divert into P. A shut gate crossing has no second public entrance.
- **Panel F, N or S independently:** X=0, signed Z negative north, positive south. I 485.5 ↔ wait 494 ↔ C 504 ↔ refuge 524 ↔ T 544 ↔ wait 554 ↔ O 563. With sign n, C holds at X=17n before 12n; T at −17n before −12n. Cross one road per grant. Keep the 12-square refuge free to receive. If the next lane closes, wait there or cross back when safe. Use the other link via the same sidewalk if needed. O never leads through L.
- One probe at a bar. Give the exiting walker a clear landing before admitting the opposite direction. Do not dispatch a follower into an occupied approach. A denial means hold **before** the bar until the whole table and downstream exit are free. No crossing queue, passing or lane reversal. A prolonged obstruction suspends that movement; no invented detour.

## Pull-throughs · one reserved movement per bay

| Lane | Marked branch, local r,i | Stationary + | Blocked merge − | Give way on exit |
|---|---|---|---|---|
| C +r | (21,−28.5) → (34,−15.5) → (91.5,−15.5) → (104.5,−28.5) | 50,−15.5 | 63,−15.5 | triangle 99.5,−23.5 |
| T −r | (81,287) → (65,271) → (−65,271) → (−81,287) | 0,271 | −36,271 | triangle −76,282 |

Decide upstream of the first tangent. Clear the gate zebra before peeling off C. Full, missed or unsafe? Continue on the same through lane. Retry on a later circuit only when released; otherwise cancel the stop. Keep the first and last 16 of the branch shared. At **+**, transfer only while stopped, across the gold 2-stud sill to the landing. No moving foot path across the bay. For collection, keep the car at + until the buyer returns via J to P. Return stock to L for the reverse transfer. If unloading fails, retain the load. Once the sill is clear, advance to **−**, leaving the final 10 of straight empty. Reserve the **whole** departure diagonal and downstream gap before moving. Through traffic wins. Never wait on a triangle. If blocked indefinitely, close that bay to entries and keep bypass open; recover the stopped probe under controlled reset, not by reversing.

Dark dots show centered tangent guides, not proven steering. C 4×5.5 on R4 leaves 0.270 lateral allowance. **Willow** rejoins at (96,454.5), only 13.5 before (96,468), about 11.84 after the exit trim. **T 4.5×6.5 on R5 leaves just 0.135.** Keep sightlines and round paved unions open. COA-53 must test actual pivots, loads, braking, blocked exits and recovery on both banks before expanding either probe.

## Build boundary

COA-31: inert scene only. Keep server state by stable IDs across stream-out; missing geometry closes the affected interaction. Use bounded local reservations, no per-entity polling or full-world scans. Separate simple collision, navigation and visibility from decorative marks. [Architecture §6, host-local](../../../ARCHITECTURE.md) · [Fit](../../facility-reservations/artifacts/fit-0101-1209.md) · Approved geometry review · [Kit](../../environment-kit/artifacts/kit-0101-1119.md) · Source limits.

COA-32: time both tiers on all six. Prior timing review: at 15.60 studs/s the walk alone exceeds a minute on 18/36 starter pairs, 24/36 hiring first; adverse Willow reaches the stand in 62.98 s before actions. No traversal, throughput, gameplay, art or performance verdict here.
