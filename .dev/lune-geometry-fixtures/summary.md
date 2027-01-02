# COA-5 · Exercise protected and replaceable geometry in Lune

**Done** · [Task index](../README.md)

Parent: [COA-2](../offline-place-pipeline/summary.md)

On `develop`: [PR #8](https://github.com/coalio/grow-a-farm/pull/8) · [872c3176](https://github.com/coalio/grow-a-farm/commit/872c3176f7d096d7689306e244062f65c455eaf0).

## Objective and scope

Prove eligible scenery can change without affecting protected crops, prompts or collision.

## Decisions and verified results

The mixed fixture produced one exact mapping. Wrong paths, protected mesh changes and retargeted references were detected; repeated apply checks passed.

## Files and evidence

[Evidence inventory](artifacts/README.md)

## Limits and next action

Retain the identity and rejection controls when the asset catalog changes.

---

## Historical implementation notes

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

## Objective and scope

Run 1942 covers the mixed eligibility and preservation scenario in Architecture §§7.2–7.3. It uses the locally accepted COA-4 place audit and the built production place as inputs. The base is `a8e44170a113209b171bf9a671cce4633a3fd189` on `test/lune-geometry-fixtures`. Before editing, the accepted 89,924-byte patch matched SHA-256 `2f3b942be76cb7f6d3cc2de51ee73c23bb3908a26337896c48c25de8068d13a3`. Native SessionStart fingerprint `21038bfb44cfaa20ac43434d8a3f07a1a4c014013b4eac6adddd302a531ee0b9`, all 25 dirty snapshot keys and blobs, and all 25 live hashes matched the external dependency inventory. The index had no staged changes.

## Implementation

- `tools/build/test-mixed-geometry.luau` writes and reopens a temporary mixed place beside a one-entry manifest, catalog and synthetic replacement model. The test checks the exact source, chunk, path and replacement mapping and finds the substituted mesh at that path. Two protected crops have different identities, prompts, transforms and independently named colliders. One crop shares the scenery source mesh URI. Each collider and crop point to each other through serialized references, and the test compares their actual reopened instance identities.
- The oracle checks fixtures before and after apply, then restores the single mesh URI on a disposable readback and compares the entire normalized scene with raw. Three negative controls exercise wrong report path, protected mesh substitution and a retargeted reference between two valid crops. The existing COA-4 contract handles broad eligibility and path-safety cases.
- Audit and repeated apply agree on normalized place content. The same raw bytes, manifests and revision yield matching logical apply reports and each successful apply report binds to its own published bytes. Reapplying a distinct transformed copy and submitting a truncated binary both produce current rejected reports and preserve the previous final. A clean retry yields a matching success report.
- The first fixture-only run failed on exact equality against the authored 45-degree CFrame. Inspection of the raw readback found a rotation component difference of about `7.75e-7`. The fixture compares authored rotation components within `2e-6` and positions exactly. It also compares the full normalized reopened raw and restored output exactly. The failure occurred before invoking the validator. No validator defect or production edit resulted.

## Verification and review

The three npm checks, existing Lune audit contract and corrected mixed fixture all exited 0 in the requested order. See [commands and output](artifacts/validation.md). Rechecked the original native fingerprint, COA-4 hashes, and index before review. The deliverables are this task record, its validation evidence and the standalone fixture. Verbose evidence and generated fixtures are in ignored `dist/coa5-1942-*` directories. The production build is `dist/grow-a-farm.rbxl`.

Architecture §9 performance assessment is N/A for runtime and authored content. Only explicitly invoked offline tests run additional Lune work on this bounded synthetic scene. The fixture exercises substitution behavior using synthetic URIs. No shipped assets or rendering policy changed, so the test provides no engine, physics, ownership/access, instancing, renderer or budget phone/tablet evidence. Native architecture approval and final Stop are recorded by the native gate separately from the reviewed bytes.
