# COA-48 0101-1847 offline validation

The checkout was `.`, on `feat/fountain-isometric-arrival` at `a8e44170a113209b171bf9a671cce4633a3fd189`. Root `[local run ID]` and turn `[local run ID]` ran under the admitted default/xhigh native context. The protected SessionStart fingerprint was `b7d8d048d13e2f9e02daa3e1e2f93c51f61b76ff8a3b3f1b1b05fb2511fdb75c`. The portable patch was 65,828 bytes, SHA-256 `3286339bcdb1531a4e5fde98db51c7960934a3eaa9b955a66ea0a2108fe8da60`. `dist/coa48-recovery-1847-input.json` holds the recovered path-by-path proof and has SHA-256 `f9e44dd47c08d98b1b7b13b025b531ca10c306e71e2732910aa790f5ac14c908`.

The installed versions were Node 24.14.1, npm 11.11.0, roblox-ts 3.0.0, Rojo 7.8.1 and Lune 0.11.2. Logs, compiler proof and command exit ledger are in `dist/coa48-1847/`. Git used optional locks disabled. No Studio, remote action, staging, commit or release occurred.

| Command | Actual exit and result |
| --- | --- |
| `/usr/bin/python3.14 -B f48_1847_materialize.py pre` → `git --no-optional-locks apply --check <1814 portable patch>` → `pre` → `git --no-optional-locks apply <same patch>` → `post` | Five exits 0. Verified 196 startup files and 91 protected dirty snapshots, then all 205 recovered modes, sizes and hashes, 101 dirty paths and all 12 task paths. Applied the portable patch once. |
| `sh tools/build/six-farm-graybox/build.sh` before implementation | Exit 0. The rebuilt 1814 binary matched the frozen SHA-256 and was saved as `dist/coa48-1847/recovered.rbxl`. |
| `lune run tests/fountain-spawn-ring/place.luau dist/coa48-1847/recovered.rbxl` | Expected exit 1. The reopened 1814 place failed at “review camera bootstrap missing.” The same mount test also requires bootstrap and child ModuleScript Sources to match the actual isolated compiler outputs. |
| `lune run tests/fountain-spawn-ring/runtime.luau dist/coa48-1847/recovered.rbxl server` | Expected exit 1. The modeled publication received a clone with a named HumanoidRootPart and no PrimaryPart. The server now sets the clone's own root explicitly before world/player publication. This reproduction makes no claim about the factory's actual engine defaults. |
| First candidate build | Exit 1. An edit helper stopped on a project JSON indentation mismatch after changing the compiler output layout. Rojo then reported the old missing mount path. Corrected the mappings and ran the candidate build again. |
| `sh tools/build/six-farm-graybox/build.sh` on the corrected candidate and on final inputs | Both exits 0. The second build matched the first candidate's full SHA-256. |
| `./node_modules/.bin/eslint src` → `npm test` → `npm run build` → `npm run test:place` | Four exits 0 in order. Dependency-cruiser checked 49 modules and 98 edges. All 11 Lunit tests passed. Build verified a fresh `no_candidates` apply report, exact source and file provenance, and all six validations. Production reopening passed entry-point, framework and test isolation checks. |
| `rojo build dist/coa48-1847/one-start.project.json -o dist/six-farm-graybox-one-start.rbxl` → `lune run tests/six-farm-graybox/check.luau dist/six-farm-graybox-one-start.rbxl` | Two exits 0. Copied the project description from the protected startup with the relative path adjusted for this ignored-directory copy. The protected JSON SHA-256 was `f5d2760f7694d6bb44fdb7e351b78d75b805b155b8acf4a4746e001c11b9d9f2`. The resulting one-start place matched the accepted bytes and passed its ten negative geometry controls. |
| `lune run tests/fountain-spawn-ring/place.luau` on the final review build | Exit 0. Reopened the four isolated scripts, verified the bootstrap and game camera Sources, compared the serialized world subtree byte-for-byte to the one-start world, and verified all six outward slots, escape probes, transport absence and production isolation. |
| `lune run tests/fountain-spawn-ring/runtime.luau dist/six-farm-graybox.rbxl server` and `client` | Both exits 0 on final bytes. Six server lifecycles including owned PrimaryPart at publication, stale/duplicate callbacks, blocked landings and missing, disabled or partial support, disconnect, fallback and reuse. Six client readiness lifecycles including delay, partial support, recovery, timeout and stale generation. |
| `lune run tests/fountain-spawn-ring/camera.luau dist/six-farm-graybox.rbxl` | Exit 0 on final bytes. The reopened bootstrap required its own reopened ModuleScript. The harness verified one binding across six slot cycles and one teardown unbind, plus current-root follow, absent/old/replacement avatar, diagonal orientation, aspect and camera replacement, and modeled accepted, rejected and ignored projection requests. |
| `lune run tests/six-farm-graybox/production.luau "$(git --no-optional-locks rev-parse HEAD)"` | Exit 0. Both wheat places reopened with their pinned bytes. The production apply report, manifest and catalog identities matched. |
| `rojo sourcemap default.project.json --include-non-scripts --output dist/coa48-1847/production-sourcemap.json` → `node dist/coa48-1847/compiler-proof.cjs` | Source map exited 0. The first compiler proof exited 1 because a local variable shadowed Node's CommonJS `module` binding. Renaming it yielded exit 0 and confirmed exact camera source, matching fresh isolated and standard camera output, four isolated source inputs and no review source, output files or mounts in production. |
| `git --no-optional-locks diff --check` and index readback | Exit 0. The index has no staged changes. |

| Output or source | Bytes | SHA-256 |
| --- | ---: | --- |
| `dist/six-farm-graybox.rbxl` | 253746 | `a6e291cc71490ed7f868752fd1a85db23c88d56b1a39362fb65f93bbe983462a` |
| `dist/coa48-1847/recovered.rbxl` | 251754 | `73c8564cf6362588e9f3b9835c2473738304e8994b0017b9c693b3cb5a79d81c` |
| `dist/six-farm-graybox-one-start.rbxl` | 242977 | `2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43` |
| `dist/raw/grow-a-farm.rbxl` and `dist/grow-a-farm.rbxl`, each | 108028 | `96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258` |
| `dist/place-audit.json` | 1319 | `d381b299d0d02324e3115644709e0890624fce1e781f5c7cefb4d9625a4cf03f` |
| Original `src/client/controllers/camera/isometric-camera.ts` | 2241 | `d3e239d9409490b8590c1e0911dcaa0adf88308455e0ab4c8963764052a54951` |
| Compiled camera ModuleScript Source in review and production output | 2434 | `fdf3a38fb762732305cf221f55b9ade8e6ab167f6e07852a7e76d68e3160e99b` |
| Compiled review `FountainCamera.client.luau` |  | `c3522ebe8734cba4498cc4a46e9d4f74340419d17386a676c2b32e8688dd500d` |
| Recovered `tsconfig.json` |  | `11c5e87c2eef8e1bff1666f9a3891412b54d7eb8985f27fbdbe354494a7235cf` |

The harness proves behavior at a deterministic script boundary. Actual client projection, first useful view, standard keyboard and touch steering, streamed ground, neutral avatar behavior and sustained mobile resource use remain pending.
