# COA-6 · Route build and tag CI through validated output

**Done** · [Task index](../README.md)

Parent: [COA-2](../offline-place-pipeline/summary.md)

On `develop`: [PR #8](https://github.com/coalio/grow-a-farm/pull/8) · [577bc153](https://github.com/coalio/grow-a-farm/commit/577bc153627e15bd5ca36bbe14b47837311b2284).

## Objective and scope

Gate the place and audit report on the same successful validation run.

## Decisions and verified results

The tag-only trigger is unchanged. Local build and place checks passed; GitHub ran both build and commit checks for PR #8. This did not run the release job.

## Files and evidence

[Evidence inventory](artifacts/README.md)

## Limits and next action

Treat the report and place as a pair; do not infer deployment or rollback readiness.

---

## Historical implementation notes

The following describes the original local run, before Git integration. Paths are repository-relative. Consult the checkpoint above for current scope.

Run 2051 in `.`, branch `ci/validated-place-pipeline`, at `a8e44170a113209b171bf9a671cce4633a3fd189`. The objective is to require the offline validated place before either CI handoff. The intake index and tracked tree were clean. The 28 approved COA-4 and COA-5 input paths remain untracked and match their intake digests. The three COA-5 `100644` patch entries match the approved SHA-256 `2487ebeea9959664cb48dcc9e74f73ded54ebadd17611e14d7238ff555a469eb`.

## Implementation

- `package.json` keeps `npm run build` and `npm run build:fixture` as entry points. A build compiles and runs Rojo once into `dist/raw/grow-a-farm.rbxl`, then runs the pinned Lune audit CLI in apply mode with the repository manifest, catalog and current Git revision. The validator publishes `dist/grow-a-farm.rbxl` and `dist/place-audit.json` via its existing separate renames.
- The same npm invocation requires Lune exit 0 and a replacement report file. It checks mode and schema, accepts `validated` or explicit `no_candidates`, checks all six validation statuses and binds the report to the Git revision, exact raw and final bytes and SHA-256, and current manifest and catalog hashes. The verifier relies on the approved validator's rename contract and supported one-writer, stable-input model. As with the validator, this path uses Linux and GNU coreutils.
- `.github/workflows/build.yml` and `.github/workflows/release.yml` run `npm test`, the shared build and `npm run test:place` on the final before any handoff. Both retain the exact report as `grow-a-farm-place-report`. The build artifact name `grow-a-farm-place` and release asset basename `grow-a-farm.rbxl` are preserved. Static comparison verified trigger, permission, pin and release checks against HEAD, including the tag regex, fetch depth, freshly fetched master-tip equality and `--verify-tag`. Commit validation stays independent.

## Verified results

The initial real build succeeded but the RED check exited 1 for the missing apply report. The final standalone run passed `npm test` (11 tests), `npm run build`, `npm run test:place`, both Lune suites against suitable raw input in fresh directories, and `npm run build:fixture`. Both real workflow prefixes passed their valid control and recovery with one sentinel hit each. Each wrong-version manifest run exited 1, emitted a fresh rejected report with failed eligibility, preserved its prior final and valid catalog, and had zero sentinel hits. The direct apply probes independently exited 1 for the same reason. See [validation and Linear excerpt](artifacts/validation.md), [check output](artifacts/check-output.log) and [workflow provenance](artifacts/workflow-provenance.json).

## Failures and resolutions

- The first wiring used Node synchronous subprocess calls. The local sandbox returned `spawnSync git EPERM` and the build exited 1 before apply. The npm shell now invokes Git and Lune directly, then runs Node for report verification. The first attempt output remains in `dist/run-2051/npm-build-iteration1.log`.
- The focused Lune suite uses an explicit `/tmp` fixture. A local mktemp adapter redirected that case inside the checkout. Its first redirect parent was under a Rojo mount and the preliminary raw place had one extra serialized instance. The parent moved to ignored, unmapped `DevPackages/`. Clean standalone and independent workflow-copy checks passed and the 131-instance final matched its raw bytes. The approved suite and inputs stayed intact.
- The first inventory capture included the task summary and its own output file. Intake recheck flagged the self-entry. Filtering those two task paths recovered the original 28-path inventory. Every original digest and the exact path set verified, and the COA-5 subset patch hash matched.

## Performance and remaining limits

Architecture §9 runtime performance is N/A for the verified inputs. No runtime source or authored content changed, and the no-candidate final is byte-identical to raw. Offline cost includes one Rojo build, the existing Lune round trip and linear hashing of the raw and final plus the small inputs. Sharing one npm entry point avoids a second compile and Rojo build per invocation. Reusing the apply report alone would avoid the final read at the cost of dropping the check that the actual final matches the separately published report. Budget-phone and tablet behavior is outside this offline verification. Any future nonzero substitution needs §7–8 engine, asset-access, visual, physics and device evidence. Hosted workflows, Studio, device tests and release readiness were outside run 2051. Native architecture review and the fresh conclusion are routed by Stop after this evidence is complete.
