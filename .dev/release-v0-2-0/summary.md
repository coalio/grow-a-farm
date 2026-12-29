# Release v0.2.0

The owner requested merging [PR #5](https://github.com/coalio/grow-a-farm/pull/5) and releasing the game. Use the next minor version after v0.1.0 because harvesting and storage add playable functionality. Integrate through develop, promote to master, then tag the release commit and verify the downloadable place produced by the release workflow.

## Preflight

PR #5 contains the reviewed refactor at e0a5291. Both Build and Commit validation passed on the push and pull request. The earlier architecture review passed. The [feature record](../farm-map-harvest/summary.md) covers the Studio scenarios and performance limitations. The [owner-approved v0.x exception](../release-v0-1-0/summary.md) defers physical budget-phone and tablet sign-off and offline asset optimization until MVP, expiring before v1.0.0. No new exception is needed.

## Verified integration and release preparation

[PR #5](https://github.com/coalio/grow-a-farm/pull/5) merged into develop at [7ea6322](https://github.com/coalio/grow-a-farm/commit/7ea63227684f11d598aa6ad93e18a862a42a7e24) with the same tree as e0a5291. The merged [build](https://github.com/coalio/grow-a-farm/actions/runs/52414303271) and [commit checks](https://github.com/coalio/grow-a-farm/actions/runs/52414303299) passed.

Aligned the private npm and Wally package versions and their generated lockfiles with the planned v0.2.0 tag. The release preparation changes only this record and package versions. It has no runtime, content or device performance impact. No dependency versions changed.

Before and after the version update, npm test passed all 11 unit tests and the architecture checks across 46 modules and 97 imports. The build, production place check, commit validator self-test, npm audit and diff whitespace checks passed. Both builds produced the same 108,037-byte place with SHA-256 `8434aff40f2ac88d150561ed70c9e7c15bcfa59b35d19503afbfe795664de9c5`.

## Player changes since v0.1.0

Follow the path to harvest wheat automatically. Walk onto the marked delivery pad to store the load. The shared field regrows after 20 seconds. Carried and stored quantities are private to each player and last for the session.

## Release verification

Use the develop-to-master PR checks and the [tag workflow](https://github.com/coalio/grow-a-farm/actions/workflows/release.yml) for the post-merge evidence. Verify the annotated tag points to the master merge, download the [release asset](https://github.com/coalio/grow-a-farm/releases/download/v0.2.0/grow-a-farm.rbxl) and compare it with the verified build. The [v0.1.0 release](https://github.com/coalio/grow-a-farm/releases/tag/v0.1.0) remains available for fallback. No data migration is involved.
