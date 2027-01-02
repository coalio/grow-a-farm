# COA-50 · Audit graybox views with full-height blockers

**In progress · paused** · [Task index](../README.md)

Parent: [COA-22](../camera-visibility/summary.md)

Separate GitHub branch: [wip/coa-50-sightlines](https://github.com/coalio/grow-a-farm/tree/wip/coa-50-sightlines) · [4602be78](https://github.com/coalio/grow-a-farm/commit/4602be78894ce237a377f23cf2b74f6a8633c55e).

## Objective and scope

Compare clear and full-height views at decision points across all six farms.

## Decisions and verified results

The frozen input combines the COA-48 camera with the COA-41 geometry change exactly once. Stopped before implementation or matched builds. A missing index record for an untracked path is not a tracked empty file.

## Files and evidence

[Branch and resume point](artifacts/checkpoint.md) · [view matrix](artifacts/view-matrix.md) · [Evidence inventory](artifacts/README.md)

## Limits and next action

Do not replay the fence patch. Verify the baseline, then build matched places and check join, reset, forks, crossings, gates, interiors and returns with the real controller across desktop and simulated layouts.
