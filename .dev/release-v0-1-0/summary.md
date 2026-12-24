# Release v0.1.0

Integrate the camera and base map into develop, promote develop to master, publish the v0.1.0 GitHub release with the built place, and return the working copy to develop.

## Verified integration

[PR #2](https://github.com/coalio/grow-a-farm/pull/2) merged commit `e7cd24d` into develop at `fb12b96` after both push and PR build and commit checks passed. See the [feature record](../isometric-camera-base-map/summary.md) for Studio validation and remaining hardware coverage.

## Owner-approved release exception

On 2026-12-24 the repository owner approved deferring the Lune optimization and asset-validation stage and physical budget-phone/tablet sign-off for v0.x.x releases under ARCHITECTURE.md sections 7–8. Start real-device testing and optimization at the game MVP. The exception expires before v1.0.0. CI, standard build checks and architecture review remain required. The early releases have no offline optimization report or verified sustained device performance. This decision records an exception, without certifying any unmeasured results.

## Release verification

The record itself has no runtime impact. Use the develop-to-master PR for final CI and the v0.1.0 tag workflow for the publication result. Verify the tag targets the master merge commit and the release contains a nonempty grow-a-farm.rbxl. The [GitHub release](https://github.com/coalio/grow-a-farm/releases/tag/v0.1.0) and Actions history are the post-merge records.
