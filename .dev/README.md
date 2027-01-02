# Grow a Farm · task archive

**Start here:** [GitHub branches and exact commits](version-worktrees/artifacts/README.md) · [roadmap](linear-playable-roadmap/summary.md) · [repository rules](../AGENTS.md).

This is a handoff on `develop`, not a release. The wheat build is a comparator, not a qualified release candidate. Use the corrected [field geometry](six-farm-envelope-fit/summary.md) for new work, not the older scene used for [route sweeps](graybox-route-sweeps/summary.md). [Fountain arrivals](fountain-spawn-ring/summary.md) and [camera views](graybox-sightlines/summary.md) are paused. Do not start live checks from an archived procedure.

## How to resume

Read the current summary before any historical notes. Check the current issue and the referenced revision. A completed study, fixture, comparison or decision does not confer gameplay or release approval. Reuse the same slug and update `summary.md` and `artifacts/` together. Do not commit credentials, machine-specific records or generated places. Design previews and notes do not enter the production build.

## Worked tasks

31 issue records, 5 earlier fountain subtasks, 4 project records and 7 pre-existing task histories. Unstarted backlog items are not work history. Issue statuses are a snapshot; a paused parent is not a running worker.

| ID | Task | Recorded state | GitHub |
|---|---|---|---|
| COA-2 | [Offline place pipeline and harvest preservation](offline-place-pipeline/summary.md) | Done | — |
| COA-3 | [Wheat loop verification](wheat-loop-verification/summary.md) | Done | — |
| COA-4 | [Validate raw places and emit a separate Lune output](lune-place-audit/summary.md) | Done | [PR #8](https://github.com/coalio/grow-a-farm/pull/8) · [8af7404a](https://github.com/coalio/grow-a-farm/commit/8af7404a2739b817776f0590926dfa6aef82f069) |
| COA-5 | [Exercise protected and replaceable geometry in Lune](lune-geometry-fixtures/summary.md) | Done | [PR #8](https://github.com/coalio/grow-a-farm/pull/8) · [872c3176](https://github.com/coalio/grow-a-farm/commit/872c3176f7d096d7689306e244062f65c455eaf0) |
| COA-6 | [Route build and tag CI through validated output](validated-place-pipeline/summary.md) | Done | [PR #8](https://github.com/coalio/grow-a-farm/pull/8) · [577bc153](https://github.com/coalio/grow-a-farm/commit/577bc153627e15bd5ca36bbe14b47837311b2284) |
| COA-7 | [Pin the route, device protocol and release controls](baseline-device-route/summary.md) | Done | — |
| COA-8 | [Compare the shipped wheat walk with the validated place](wheat-walk-parity/summary.md) | Done | — |
| COA-9 | [Desktop measurements for the one-field wheat loop](one-field-baseline/summary.md) | Done | [PR #9](https://github.com/coalio/grow-a-farm/pull/9) · [63c8b7c5](https://github.com/coalio/grow-a-farm/commit/63c8b7c5bb7a7fcd9a2dcca4468d682618cce585) · [wip/coa-9-resource-sampler](https://github.com/coalio/grow-a-farm/tree/wip/coa-9-resource-sampler) |
| COA-10 | [Record the internal wheat regression verdict](wheat-regression-verdict/summary.md) | Done | — |
| COA-11 | [Art direction and environmental design](art-direction/summary.md) | Done | — |
| COA-12 | [World dimensions, scale and spatial planning](world-scale-planning/summary.md) | Done | — |
| COA-13 | [Complete server map blockout](server-map-blockout/summary.md) | In progress · paused | — |
| COA-16 | [Individual farm plot design](individual-farm-design/summary.md) | In progress · paused | — |
| COA-17 | [Building footprints and expansion reservations](building-footprints/summary.md) | Done | — |
| COA-21 | [Spawn placement and player orientation](spawn-orientation/summary.md) | In progress · paused | — |
| COA-22 | [Camera visibility and obstruction handling](camera-visibility/summary.md) | In progress · paused | — |
| COA-23 | [NPC and vehicle navigation planning](navigation-planning/summary.md) | Done | — |
| COA-27 | [Set the countryside palette and landmark silhouettes](countryside-art-studies/summary.md) | Done | — |
| COA-28 | [Specify a reusable mobile environment kit](environment-kit/summary.md) | Done | — |
| COA-29 | [Draw the complete top-down server plan](server-overhead-plan/summary.md) | Done | — |
| COA-30 | [Dimension plaza, roads and farm envelopes in studs](world-stud-schedule/summary.md) | Done | — |
| COA-31 | [Graybox the full road network and six clearings](six-farm-graybox/summary.md) | Done | [PR #10](https://github.com/coalio/grow-a-farm/pull/10) · [33f84db8](https://github.com/coalio/grow-a-farm/commit/33f84db8168ae3642feb3f654ecf15dc8e6c45d4) |
| COA-38 | [Zone the circular farm from its entrance inward](farm-entrance-zoning/summary.md) | Done | — |
| COA-40 | [Specify starter and maximum facility reservations](facility-reservations/summary.md) | Done | — |
| COA-41 | [Check maximum envelopes against all six transforms](six-farm-envelope-fit/summary.md) | Done | [PR #11](https://github.com/coalio/grow-a-farm/pull/11) · [cc02f480](https://github.com/coalio/grow-a-farm/commit/cc02f4802dddd56e100be26ce994ca19e5bc4e33) |
| COA-48 | [Distribute spawn points around the fountain ring](fountain-spawn-ring/summary.md) | Todo · paused | [wip/coa-48-fountain-arrivals](https://github.com/coalio/grow-a-farm/tree/wip/coa-48-fountain-arrivals) |
| COA-50 | [Audit graybox views with full-height blockers](graybox-sightlines/summary.md) | In progress · paused | [wip/coa-50-sightlines](https://github.com/coalio/grow-a-farm/tree/wip/coa-50-sightlines) |
| COA-52 | [Map shopper, worker, car and truck lanes](six-farm-circulation/summary.md) | Done | — |
| COA-53 | [Probe route widths and blocked-path recovery in graybox](graybox-route-sweeps/summary.md) | Done | [wip/coa-53-route-sweeps](https://github.com/coalio/grow-a-farm/tree/wip/coa-53-route-sweeps) |
| COA-227 | [Parallel Studio isolation and recovery](studio-worker-isolation/summary.md) | Canceled | [archive/coa-227-studio-isolation](https://github.com/coalio/grow-a-farm/tree/archive/coa-227-studio-isolation) |
| COA-228 | [Verify read-only isolation for native review roles](native-review-isolation/summary.md) | Canceled | — |
| History | [Architecture and mobile performance standards](architecture/summary.md) | Historical | — |
| History | [Repository and toolchain setup](project-setup/summary.md) | Historical | — |
| History | [Rojo and Studio synchronization](sync-roblox-studio/summary.md) | Historical | — |
| History | [Farm map and wheat harvest](farm-map-harvest/summary.md) | Historical | — |
| History | [Isometric camera and base map](isometric-camera-base-map/summary.md) | Historical | — |
| History | [v0.1.0 release record](release-v0-1-0/summary.md) | Historical | — |
| History | [v0.2.0 release record](release-v0-2-0/summary.md) | Historical | — |
| COA-48 subtask | [Pin the post-graybox fountain baseline](fountain-baseline-pin/summary.md) | Blocked historical card | [33f84db8](https://github.com/coalio/grow-a-farm/commit/33f84db8168ae3642feb3f654ecf15dc8e6c45d4) |
| COA-48 subtask | [Define six safe slots and facing](fountain-slot-layout/summary.md) | Archived subtask | [ec826e19](https://github.com/coalio/grow-a-farm/commit/ec826e1997a95ad37fa355f1a2cc7dc963f32340) |
| COA-48 subtask | [Specify spawn selection and delayed readiness](fountain-fallback-contract/summary.md) | Archived subtask | [32b9174e](https://github.com/coalio/grow-a-farm/commit/32b9174eb06a59b815b37c2f861366ef44eafc56) |
| COA-48 subtask | [Implement fountain arrivals and respawns](fountain-arrival-implementation/summary.md) | Archived subtask | [5170eb4a](https://github.com/coalio/grow-a-farm/commit/5170eb4aa4e83add587d53293d44977a3e394aeb) |
| COA-48 subtask | [Verify arrivals and delayed fallback](fountain-arrival-verification/summary.md) | Archived subtask | [4d7b7027](https://github.com/coalio/grow-a-farm/commit/4d7b7027e348ffe55036734f1e29af84d228671f) |
| Project | [Project onboarding](project-onboarding/summary.md) | Recorded | — |
| Project | [December 31 handoff](overnight-coordination-20261231/summary.md) | Historical | — |
| Project | [Playable roadmap and dependencies](linear-playable-roadmap/summary.md) | Plan recorded | — |
| Project | [Version the worktrees and task archive](version-worktrees/summary.md) | Integration record | — |
