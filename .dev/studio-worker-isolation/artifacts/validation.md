# Offline validation

All fixtures use inert Python objects and invented values. The Python commands use `-B` to avoid bytecode caches.

## Red, green, and refactor

- Ran `python3 -B -m unittest discover -s .dev/studio-worker-isolation/artifacts -v` against a behaviorless interface. Exit 1. The 14 tests reported 98 failing assertions. Constructor cases raised `AssertionError: ValueError not raised`. Ingress cases received `'control.unimplemented'` instead of the expected dispatch or control code.
- Ran the same command after implementing construction and ingress, leaving reply and observation stubs. Exit 1. There were 38 failures, including missing `discovery.empty`, `control.reply_id`, `control.malformed_reply`, `control.binding`, `control.clock`, `control.call`, `control.coverage`, `control.guard`, `control.revoked`, `control.expired`, `remote.nonempty`, `remote.protocol`, `remote.rpc_error`, and `remote.tool_error` outcomes. The shape, binding, and authorization ingress controls passed.
- Implemented terminal reply handling and observation. The same command exited 0 with 14 passing tests.
- Ran `PYTHONPATH=.dev/studio-worker-isolation/artifacts python3 -B -m unittest -v test_owner_gate.OwnerGateTests.test_fresh_snapshot_cannot_cover_an_elapsed_observation_gap test_owner_gate.OwnerGateTests.test_overlapping_evidence_keeps_lane_current_until_original_reply_cutoff`. Exit 1. A replacement snapshot at the old cutoff produced `discovery.dispatch` in the idle lane and `discovery.empty` in the pending lane. The overlapping-evidence positive control passed.
- Retained the last accepted evidence cutoff and ran the full command. Two assertions still observed `control.expired` instead of `control.closed` on a subsequent call to the already sealed lane. Moved that terminal-state check ahead of reevaluating evidence in request handling. Renamed the positive control to `test_overlapping_evidence_keeps_lane_current` to reflect its actual assertion.
- Reran `python3 -B -m unittest discover -s .dev/studio-worker-isolation/artifacts -v`. Exit 0, 16 tests passed. The suite covers A/B dispatch and native receipts, absent/null namespace, explicit non-error, malformed and oversized JSONL, extra fields, origin/role/root/turn/call/run/ticket mismatches, stale generation, replay, revocation, guard/coverage/phase, editor and child denial, overlap in both receipt orders with equal native IDs and calls, crossed and unsolicited replies, duplicates, ambiguity, both remote error classes, nonempty lists, late replies and observation gaps.

## Worktree checks

```sh
npm_config_offline=true npm_config_logs_max=0 npm_config_update_notifier=false npm ci --offline --ignore-scripts --no-audit --no-fund
export PATH="$HOME/.rokit/tool-storage/rojo-rbx/rojo/7.8.1:$HOME/.rokit/tool-storage/lune-org/lune/0.11.2:$PATH"
export npm_config_offline=true npm_config_logs_max=0 npm_config_update_notifier=false
npm test
npm run build
npm run test:place
```

- Cached dependency restoration exited 0 with 193 packages. Node was v24.14.1, npm was 11.11.0, and Python was 3.10.12. Direct paths selected the installed, pinned Rojo and Lune binaries.
- `npm test` exited 0. Dependency Cruiser reported 46 modules and 97 dependencies with no violations. ESLint completed and Lunit passed all 11 tests.
- `npm run build` exited 0 and generated `dist/grow-a-farm.rbxl`.
- `npm run test:place` exited 0. The serialized place passed its production entry point, Flamework, and test isolation checks.

## Mount and distribution check

The first inline check reached the workflow assertions, then indexed the shell words as though the YAML `run:` prefix were absent. The corrected check splits at the release subcommand and checks its full argument list. It exited 0 and reported 66 distinct mapped paths. It verified that no task files or Python files are in the Rojo sourcemap, the npm package is private, the check ran against a built place, and both workflows select only the place for distribution.

```sh
set -o pipefail
$HOME/.rokit/tool-storage/rojo-rbx/rojo/7.8.1/rojo sourcemap default.project.json --include-non-scripts | python3 -B -c '
import json
import shlex
import sys
from pathlib import Path

stack = [json.load(sys.stdin)]
paths = set()
while stack:
    instance = stack.pop()
    stack.extend(instance.get("children", []))
    paths.update(instance.get("filePaths", []))

for runtime in ("server", "client", "shared"):
    assert any(path.startswith(f"out/{runtime}/") for path in paths)
task = Path(".dev/studio-worker-isolation").resolve()
assert all(not Path(path).resolve().is_relative_to(task) for path in paths)
assert all(Path(path).suffix != ".py" for path in paths)
assert json.loads(Path("package.json").read_text())["private"] is True
build = Path(".github/workflows/build.yml").read_text()
release = Path(".github/workflows/release.yml").read_text()
assert [line.strip() for line in build.splitlines() if line.strip().startswith("path:")] == [
    "path: dist/grow-a-farm.rbxl"]
uploads = [shlex.split(line.split("gh release create ", 1)[1]) for line in release.splitlines()
           if "gh release create " in line]
assert uploads == [["$GITHUB_REF_NAME", "dist/grow-a-farm.rbxl", "--verify-tag", "--generate-notes",
                    "--title", "$GITHUB_REF_NAME"]]
assert Path("dist/grow-a-farm.rbxl").stat().st_size > 0
print(f"PASS {len(paths)} distinct mapped paths, task excluded, and only the place selected for CI distribution")
'
```
