# Integration and branch matrix

[All commit IDs](checkpoints.json) · [Task index](../../README.md)

| Destination | Scope | Merge |
|---|---|---|
| [PR #8](https://github.com/coalio/grow-a-farm/pull/8) | ci(build): integrate the reviewed offline place pipeline | [d5135266](https://github.com/coalio/grow-a-farm/commit/d51352663f61daa2444c35b81ed6e93efd750923) |
| [PR #9](https://github.com/coalio/grow-a-farm/pull/9) | test(studio): integrate the reviewed wheat sampler and exporter | [4ed8419b](https://github.com/coalio/grow-a-farm/commit/4ed8419b487969d396111a396a27193432f97ca6) |
| [PR #10](https://github.com/coalio/grow-a-farm/pull/10) | feat(world): integrate the isolated six-farm graybox | [6fe1ac37](https://github.com/coalio/grow-a-farm/commit/6fe1ac3790e3fbf1e4b139b7852b7011aa1494c2) |
| [PR #11](https://github.com/coalio/grow-a-farm/pull/11) | fix(world): integrate field clearance and six-farm envelope checks | [f29fb5a6](https://github.com/coalio/grow-a-farm/commit/f29fb5a6e8def61adcbe45ef32e8bca80b44e61b) |

| Kept separate | Checkpoint | Why |
|---|---|---|
| [wip/coa-9-resource-sampler](https://github.com/coalio/grow-a-farm/tree/wip/coa-9-resource-sampler) | [9ded0772](https://github.com/coalio/grow-a-farm/commit/9ded0772cf19a5bbac3e12c3798934c3e7e7f795) | Later resource harness lacks final acceptance; the 0415 sampler is integrated. |
| [wip/coa-48-fountain-arrivals](https://github.com/coalio/grow-a-farm/tree/wip/coa-48-fountain-arrivals) | [4d7b7027](https://github.com/coalio/grow-a-farm/commit/4d7b7027e348ffe55036734f1e29af84d228671f) | Live multiplayer and delayed-streaming evidence missing. |
| [wip/coa-50-sightlines](https://github.com/coalio/grow-a-farm/tree/wip/coa-50-sightlines) | [4602be78](https://github.com/coalio/grow-a-farm/commit/4602be78894ce237a377f23cf2b74f6a8633c55e) | Combined camera and fence input only. No matched scenes. |
| [wip/coa-53-route-sweeps](https://github.com/coalio/grow-a-farm/tree/wip/coa-53-route-sweeps) | [c88a04b3](https://github.com/coalio/grow-a-farm/commit/c88a04b39ad63340bb31d69ef64c3212542ed6db) | Pinned to the original scene, fails admission on corrected fences. |
| [archive/coa-227-studio-isolation](https://github.com/coalio/grow-a-farm/tree/archive/coa-227-studio-isolation) | [33a3a315](https://github.com/coalio/grow-a-farm/commit/33a3a31502a782df82d3364cd76ac4ae61cc00ac) | Canceled isolation experiment, kept for history only. |

The original checkout snapshots shared the same starting revision (`a8e44170a113209b171bf9a671cce4633a3fd189`). Intermediate corrections are commits in the relevant histories, not duplicate branches. Git records the executable bit but does not reproduce private local file permissions. Published notes omit private paths and raw operational logs. A source inventory refers to pre-archive inputs; compare it to the corresponding private original, not a sanitized note. No Studio session, release build, deployment, tag or publication is part of this handoff.
