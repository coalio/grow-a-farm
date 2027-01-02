# COA-8 · Compare the shipped wheat walk with the validated place

**Done** · [Task index](../README.md)

Parent: [COA-3](../wheat-loop-verification/summary.md)

## Objective and scope

Compare join, harvest, deposit, respawn and shared-server behavior on the three wheat inputs.

## Decisions and verified results

The shipped v0.2.0, raw and validated inputs matched. Solo, off-pad, single-credit, remount and two-client cases found no validated-only regression. Full loads hid heading and feet on all three.

## Files and evidence

[route matrix](artifacts/route-matrix.md) · [Evidence inventory](artifacts/README.md)

## Limits and next action

Recheck loaded turns after COA-66 in COA-73. Local recovery rehearsal does not demonstrate live recovery.
