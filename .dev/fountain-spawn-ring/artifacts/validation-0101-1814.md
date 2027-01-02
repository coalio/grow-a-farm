# COA-48 0101-1814 validation

The commands ran in the isolated `feat/fountain-spawn-ring-review` worktree at base `a8e44170a113209b171bf9a671cce4633a3fd189`. The native root was `[local run ID]` and its turn was `[local run ID]`. The COA-31 startup fingerprint was `ce22a57158e310a399362fa52ef03d46433cf4c1d749e3f2402d8b44e8fc2d4d` with 91 protected snapshots. The 53,931-byte 1742 task patch SHA-256 was `2e6f08f5ea3ba5c15cc41a59736e553ff7556273e9c5c4392818b2bb08803526`. The successful materialization receipt is `dist/coa48-recovery-1814-input.json`, SHA-256 `d7b8da97bba6fd31f46e77e498cb14448858649a9225028e9ebe6612d205872d`. The controller has the matching Library receipt and owns final protected delta and patch exports.

Commands, logs and proofs were retained in ignored `dist/coa48-1814/`. The installed tools used were Node 24.14.1, npm 11.11.0, roblox-ts 3.0.0, Rojo 7.8.1 and Lune 0.11.2. PATH used the existing Node and pinned Rokit tool binaries. Git reads used optional locks disabled. There were no dependency installs.

| Command or evidence | Exit and observation |
| --- | --- |
| `python3.14 -B f48_1814_materialize.py pre` → `git --no-optional-locks apply --check <task patch>` → `pre` → `git --no-optional-locks apply <task patch>` → `post` | 0, 0, 0, 0, then 1. The patch encoded executable mode for eight additions, whose pinned records were non-executable. The three existing-file mode warnings did not change their modes. Compared against the full inventory, checked the new paths were owned single-link regular files and restored their pinned `0644` modes. No second application. The second `post` exited 0 for all 204 files, 11 task paths, protected startup and reverse check. |
| `sh tools/build/six-farm-graybox/build.sh` on recovered sources | 0. Reproduced the exact 1742 output. Preserved the copy as `dist/coa48-1814/recovered.rbxl`. |
| `lune run tests/fountain-spawn-ring/runtime.luau dist/coa48-1814/recovered.rbxl server` and the same with `client` | Expected 1 and 1. Server Slot-0 blocked with no fallback still exposed the old character reference in the model. Client Slot-0 accepted support in a callback resuming after its deadline. Exact diagnostic outputs in `red-server.log` and `red-client.log`. |
| `./node_modules/.bin/rbxtsc -p tsconfig.six-farm-graybox.json --rojo six-farm-graybox.project.json --type package --luau` → `rojo build six-farm-graybox.project.json -o dist/six-farm-graybox.rbxl` → both runtime suites | 0, 0, 0, 0. Both changes cleared their reproductions. After adding partial server support and pending disconnect coverage, both focused suites passed again. |
| `./node_modules/.bin/eslint src` → `npm test` → `npm run build` → `npm run test:place` | Four exits 0 in order. Dependency check covered 48 modules and 97 edges. All 11 Lunit tests passed. Build generated a fresh `no_candidates` apply report and checked source revision, manifest/catalog identity, raw/output SHA-256 and size, and six passed validations. Place tests reopened production and verified entry points, Flamework and test isolation. |
| `lune run tests/six-farm-graybox/production.luau "$(git --no-optional-locks rev-parse HEAD)"` | 0. Reopened raw and final wheat places and validated the apply report and expected mounts. |
| `rojo build dist/coa48-1814/one-start.project.json -o dist/six-farm-graybox-one-start.rbxl` → `lune run tests/six-farm-graybox/check.luau dist/six-farm-graybox-one-start.rbxl` | 0, 0. Used the protected startup project JSON, adjusting only the relative model path for its ignored-directory copy. Protected JSON SHA-256 `f5d2760f7694d6bb44fdb7e351b78d75b805b155b8acf4a4746e001c11b9d9f2`. Matched accepted one-start bytes and passed ten geometry rejection controls. The modeled server runtime against this one-start file exited 1 at the expected Slot-1 landing assertion. |
| `rojo sourcemap default.project.json --include-non-scripts --output dist/coa48-1814/production-sourcemap.json` → `node dist/coa48-1814/compiler-proof.mjs` | 0, 0 on the final proof. The first script failed with `spawnSync git EPERM`. Replaced the child launch with direct shell Git reads of the three HEAD blobs and passed them as local files. The next assertion mistook two empty roblox-ts output directories for compiled files. Inspected both directories and corrected the assertion to reject files, then reran successfully. The script verified exact default and review configs, 44 default roots, 86 total default source inputs and zero review inputs, two isolated review roots, no review-generated files under `out/review`, and byte-identical production Rojo config and expected mounts with no review source-map entries. |
| `sh tools/build/six-farm-graybox/build.sh` → `lune run tests/fountain-spawn-ring/place.luau` → `lune run tests/fountain-spawn-ring/runtime.luau dist/six-farm-graybox.rbxl server` → same with `client` | Four exits 0. Reopened the final place, compared the serialized world subtree to the accepted one-start scene, checked both mounts, six geometries, wheat absence and six server and client lifecycle sets. |
| `git --no-optional-locks diff --check` and index readback | 0. Empty staged diff. |

## Output and provenance pins

| Path | Bytes | SHA-256 |
| --- | ---: | --- |
| `dist/six-farm-graybox.rbxl` | 251754 | `73c8564cf6362588e9f3b9835c2473738304e8994b0017b9c693b3cb5a79d81c` |
| `dist/six-farm-graybox-one-start.rbxl` | 242977 | `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43` |
| `dist/coa48-1814/recovered.rbxl` | 251702 | `0883f824cd7d21843b239b9b87ef7e4cb641000ba1e70bd935270f9f06bb6925` |
| `dist/raw/grow-a-farm.rbxl` and `dist/grow-a-farm.rbxl` each | 108028 | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| `dist/place-audit.json` | 1319 | `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f` |

The production report binds `tools/build/static-manifest.tsv` to `630d002137c9d370910fd8d121167ec4402da0e7a1d5e4e02518d16d412d9484` and `tools/build/asset-catalog.tsv` to `4292c4acc65ff2391e4ab82e18ff35a64ec254524981c83f0d7b6a8a2ce78b13`. Input, eligibility, round trip, preservation, raw immutability and publication checks all passed locally. No publication action occurred.

| Source or supporting proof | SHA-256 |
| --- | --- |
| `src/review/fountain-spawn-ring/FountainArrival.server.ts` | `696b9f7727a47abe5401a9e5d4da41ab9d55d44a9f91c9d78a260e2f7c85f353` |
| `src/review/fountain-spawn-ring/FountainReadiness.client.ts` | `9e306d0e9bdcd2cbc3b9146205fd34f7e4ef2bef58a17fb7d3be700caaab4fe8` |
| `tests/fountain-spawn-ring/place.luau` | `da075419f26988620c9cf3a2679d9c9943922a15cd7a9ca936d815aafe43866a` |
| `tests/fountain-spawn-ring/runtime.luau` | `21d16970b64354ec9d2646c31c80df7f9792f7cba1f264bafe7c1765567e58fc` |
| `tsconfig.json` | `11c5e87c2eef8e1bff1666f9a3891412b54d7eb8985f27fbdbe354494a7235cf` |
| `tsconfig.base.json` | `70be19cf075ae38ac980063d364d87f9e255ae09545aed33539b0ec875630156` |
| `tsconfig.six-farm-graybox.json` | `a63d599c8776775ace87826864ddd6e15009df28a3724719f6990d5adc5b13bf` |
| `six-farm-graybox.project.json` | `18bb68aed17a5da383ad78430ed0df56b1b457bbe8650f37465066f7218b8e5d` |
| `default.project.json` | `3e88cbb1d7340dacbacd4c6a6972af1a5e5f2556791f87daf0494ce14e74fdb1` |
| `tools/build/six-farm-graybox/build.sh` | `58d8f349d1f2c833a6af0da847f4a3538a864bafec151b3a8e279e5030978656` |
| `world/six-farm-graybox/placement.json` | `be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793` |
| `dist/six-farm-graybox-input/SixFarmGraybox.rbxm` | `4e47b7921440b29e403e0b5ea8364c0d72dd8fba4a6249d7078e9183c31def66` |
| `dist/six-farm-graybox-runtime/FountainArrival.server.luau` | `6a08c6bacac62296b1d615934cf4699331d18907f139264b8880a19acd7d65fa` |
| `dist/six-farm-graybox-runtime/FountainReadiness.client.luau` | `cf4605d6d5d9796b2a4a924e5f0451057b5aead0a4caf4fed967fe7f655e6d8f` |
| `dist/coa48-1814/compiler-proof.mjs` | `b8bdc6298f8875312401c54db2d741ad49838223062a8766282ea4b61067cf14` |
| `dist/coa48-1814/production-sourcemap.json` | `67b8cb34c4d5b955e136bfab42d3959c8a140622897846e28ba7da4403c96920` |

The offline place checks distinguish the anchored physical geometry from the modeled raycast, overlap and signal behavior. They leave engine publication, default controls, contact physics, actual streaming recovery, vehicles and device performance open. See the [operator procedure](operator.md).
