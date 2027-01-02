# COA-48 · Distribute spawn points around the fountain ring

**Todo · paused** · [Task index](../README.md)

Parent: [COA-21](../spawn-orientation/summary.md)

Work breakdown: [baseline pin](../fountain-baseline-pin/summary.md) · [slot layout](../fountain-slot-layout/summary.md) · [fallback contract](../fountain-fallback-contract/summary.md) · [arrival implementation](../fountain-arrival-implementation/summary.md) · [arrival verification](../fountain-arrival-verification/summary.md)

Separate GitHub branch: [wip/coa-48-fountain-arrivals](https://github.com/coalio/grow-a-farm/tree/wip/coa-48-fountain-arrivals) · [4d7b7027](https://github.com/coalio/grow-a-farm/commit/4d7b7027e348ffe55036734f1e29af84d228671f).

## Objective and scope

Distribute six safe arrivals on the fountain ring and handle reset, late readiness and slot retirement.

## Decisions and verified results

Reviewed offline camera and party scenario; solo slot 0 moved out and back in perspective. A clipped sign and ground number masking remain. The six-client run stopped before server or clients launched.

## Files and evidence

[Branch and resume point](artifacts/checkpoint.md) · [slot readback](artifacts/slot-readback.txt) · [Evidence inventory](artifacts/README.md)

## Limits and next action

With a new authorized Studio session, demonstrate all six joins, facing, resets, delay and recovery. Prove departure with five connected and reuse only by the replacement. Check actual client controls, not only server state.
