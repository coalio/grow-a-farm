# Specify spawn selection and delayed readiness

**Archived subtask** · [COA-48 · authoritative parent](../fountain-spawn-ring/summary.md) · [Index](../README.md)

## Objective

Keep slot ownership on the server and wait for the right character.

## Implementation and evidence

The recovery addressed stale characters and late timeouts. The modeled fallback does not prove real delayed streaming. [Files at the checkpoint](artifacts/README.md).

## Limits and next action

Test removal, slot reuse and late readiness under actual client conditions. Continue on the parent task; this record does not start a second assignment.
