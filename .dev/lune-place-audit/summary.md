# COA-4 · Validate raw places and emit a separate Lune output

**Done** · [Task index](../README.md)

Parent: [COA-2](../offline-place-pipeline/summary.md)

On `develop`: [PR #8](https://github.com/coalio/grow-a-farm/pull/8) · [8af7404a](https://github.com/coalio/grow-a-farm/commit/8af7404a2739b817776f0590926dfa6aef82f069).

## Objective and scope

Audit eligibility and write a second, validated place without mutating raw input.

## Decisions and verified results

Audit, no-op, failed rerun and alias protections passed in the isolated replay. Wheat SHA-256 remained `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`.

## Files and evidence

[Evidence inventory](artifacts/README.md)

## Limits and next action

Keep raw and final separate. Do not infer a runtime saving from this no-op.

---

## Historical implementation notes

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

Run 1749, task `local record`. Worktree `.`, branch `feat/lune-place-audit`, base `a8e44170a113209b171bf9a671cce4633a3fd189`. Verified clean at intake on native WSL `Ubuntu-22.04` (22.04.5 LTS). Read the Library dispatch and summary directly. The historical Ubuntu-24.04 restriction was superseded.

Build-tool scope covers standalone audit/apply, proof of offline preservation, and focused contract tests. Fixture expansion and npm/CI integration belong to COA-5 and COA-6. The reserve marker is checked at work boundaries. External handoff belongs to Jade.

First action is the baseline behavioral test. Evidence goes in [artifacts](artifacts/).

## Verified RED

`npm run build` succeeded before implementation. Copied its artifact to `dist/raw/grow-a-farm.rbxl` (SHA-256 `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258`). The Lune test opened this place and found both the field and the compiled server entry point. It then failed the report assertion with exit 1. See [red-1749.log](artifacts/red-1749.log). An initial invocation used a literal `--` argument and failed before reaching the assertion. The behavioral proof uses Lune's positional arguments directly. The first status capture also used zsh's reserved `status` variable and was rerun with `red_exit`.

## Implementation in progress

- Standalone Lune 0.11.2 audit/apply with TSV v1 inputs and a JSON v1 report. CLI and failure/rerun contract are documented in [tools/build/README.md](../../tools/build/README.md). No change to the pinned toolchain or existing build entry points.
- The substitution copies the checked pre-authored model's mesh content into the original anchored visual leaf. The manifest binds an exact source mesh URI and stable source/chunk IDs. Independent proxies and game-owned content stay outside the replacement. Lune checks the reopened canonical serialization both before and after reverting just the approved mesh changes in memory.
- Early integration hit two Lune 0.11.2 API details. The actual runtime version is `_VERSION` (`Lune 0.11.2+748`), so the tool uses it. Reading Workspace `CurrentCamera` and `Terrain` during reflected reference inspection creates objects in Lune. The scanner excludes these two class-specific engine roles, which cannot target a MeshPart. The full canonical comparison still covers serialized scene data.
- During integration the JSON encoder emitted empty tables as objects and populated sequences as arrays. Candidate results now use string-ordinal object keys and asset listings use URI-to-true objects for all cardinalities. Focused tests check both shapes and repeatability.
- Apply publishes the report and final by separate renames. Consumers require exit 0 for the current invocation and an exact match with the report's `after.sha256`, even after an interruption.

## Run 1749 results

| Command | Result |
| --- | --- |
| `lune run tools/build/test-place-audit.luau dist/raw/grow-a-farm.rbxl dist/coa4-red.rbxl dist/coa4-red.json` (baseline test version, before implementation) | Exit 1 at the expected missing-report assertion. [RED](artifacts/red-1749.log) |
| `npm test` | Exit 0. Dependency-cruiser checked 46 modules and 97 dependencies, ESLint succeeded, and Lunit passed all 11 tests. [Log](artifacts/npm-test-1749.log) |
| `npm run build` | Exit 0. Compiled the untouched game code and built the standard raw place. [Log](artifacts/npm-build-1749.log) |
| `npm run test:place` | Exit 0 on the standard raw output. [Log](artifacts/npm-test-place-1749.log) |
| `lune run tools/build/test-place-audit.luau dist/raw/grow-a-farm-1749.rbxl dist/coa4-contract-1749 a8e44170a113209b171bf9a671cce4633a3fd189` | Exit 0. Zero and accepted audits, stable JSON shape and byte-for-byte rerun, detached final, protected proxy, same-path failure with prior final retained, rejected reference and metadata/class/ID cases, and file aliases. [Log](artifacts/contract-1749.log) |
| Standalone audit and apply on `dist/raw/grow-a-farm-1749.rbxl` | Exit 0 each. Audit created a report and no place. Apply produced `dist/coa4-1749/grow-a-farm.rbxl`. [Audit](artifacts/audit-1749.json) and [apply](artifacts/apply-1749.json) reports. Full commands in [audit log](artifacts/audit-1749.log) and [apply log](artifacts/apply-1749.log). |
| `lune run .dev/lune-place-audit/artifacts/reopen-1749.luau dist/raw/grow-a-farm-1749.rbxl dist/coa4-1749/grow-a-farm.rbxl dist/coa4-1749/apply.json` | Exit 0. Independent readback of the COA-4 final confirmed 131 descendants, matching structure and report, and matching raw/final byte size of 108,028. [Log](artifacts/reopen-1749.log) |

The final and raw both have SHA-256 `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` and normalized XML digest `f42313681f97184ac2af240feb9b319e53801722de012a2ba3064c9346751d1b`. Actual place reference inventory was empty. The [synthetic apply](artifacts/synthetic-apply-1749.json) and [reference rejection](artifacts/rejected-reference-1749.json) reports show representative nonzero records. Synthetic URIs demonstrate the offline contract only. Reports and logs are task evidence. Generated places, test models, and exploratory serializer dumps are under ignored `dist/`.

## Reviewer handoff

- Start at [the CLI](../../tools/build/place-audit.luau), trace [path and publication handling](../../tools/build/place-paths.luau), [static eligibility and model checks](../../tools/build/static-visuals.luau), and [mount and canonical comparisons](../../tools/build/place-invariants.luau). [The focused test](../../tools/build/test-place-audit.luau) drives the real CLI against a copy of the current Rojo output. The [README](../../tools/build/README.md) and the two header-only TSV defaults complete the tool paths. All other changes are in this task record and its evidence directory.
- Confirm current worktree and index against the recorded base. Changes are untracked and unstaged. Inspect the actual new files and their data flow. [Implementation SHA-256 inventory](artifacts/implementation-1749.sha256) has digest `e4eb8b2309cc2c8ec2b821a0de1cbce1e5c6e855aae907102df1de055682255e`. From the repository root, `sha256sum -c .dev/lune-place-audit/artifacts/implementation-1749.sha256` checks the implementation bytes. Normal Stop hooks were left intact. An independent Stop-hook verdict was unavailable at this handoff.
- The tool loads the place and serializes it a bounded number of times per invocation. Offline time/memory scales with serialized scene size, reflected reference fields when opted in, and the sizes of the selected model files. The normalized comparison uses whole serialized XML to cover properties beyond a short hand-picked list. A narrower per-instance fingerprint could reduce peak offline memory at the expense of coverage, especially for properties and reference relationships absent from that fingerprint.
- Current production inputs have zero opt-ins and the separate output is byte-identical, so there is no runtime change to evaluate for this baseline. Future substitution retains the instance topology, streaming placement and separate proxy settings. On budget phones and tablets, shared mesh/material reuse may be preferable to unique replacements because it can preserve renderer instancing and culling. An actual substitution needs asset approval/access and comparison in the Roblox engine, then budget-phone and tablet tests for render time, appearance, collision and streaming. No Studio, engine/device benchmark, asset-access check or performance acceptance was run here.
- Resume at independent review of the exact worktree. COA-5 owns broader mixed fixtures and COA-6 owns pipeline integration. The run leaves the separate place and diagnostic evidence in the topic worktree for Jade.
