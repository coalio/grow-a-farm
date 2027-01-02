# COA-53 · Probe route widths and blocked-path recovery in graybox

**Done** · [Task index](../README.md)

Parent: [COA-23](../navigation-planning/summary.md)

Separate GitHub branch: [wip/coa-53-route-sweeps](https://github.com/coalio/grow-a-farm/tree/wip/coa-53-route-sweeps) · [c88a04b3](https://github.com/coalio/grow-a-farm/commit/c88a04b39ad63340bb31d69ef64c3212542ed6db).

## Objective and scope

Probe clearances, transfer and blocked-path recovery with five roles across six farms.

## Decisions and verified results

On 2931aa54 the historical 951 cases gave 895 clear and 56 expected negatives. Independent review passed; native parent reporting did not complete. Project acceptance was separate. Replay reproduced all four archived reports exactly.

## Files and evidence

[Branch and resume point](artifacts/checkpoint.md) · [scene comparison](artifacts/scene-comparison.md) · [Evidence inventory](artifacts/README.md)

## Limits and next action

The suite rejects 2cb28b51 at export with `graybox bytes differ from COA-31` (exit 2). Rebind and rerun against corrected posts, caps and rails, including the Willow and loaded-transfer controls. Do not simply remove the pin.
