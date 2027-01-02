"""Exercise both on-disk workflow prefixes in disposable local copies."""

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

import yaml


ROOT = Path.cwd()
ARTIFACTS = Path(__file__).resolve().parent
PREFIX = ["npm test", "npm run build", "npm run test:place"]
REPORT_STEP = {
    "uses": "actions/upload-artifact@v7",
    "with": {
        "name": "grow-a-farm-place-report",
        "path": "dist/place-audit.json",
        "if-no-files-found": "error",
    },
}
FILES = {
    "raw": Path("dist/raw/grow-a-farm.rbxl"),
    "final": Path("dist/grow-a-farm.rbxl"),
    "report": Path("dist/place-audit.json"),
    "manifest": Path("tools/build/static-manifest.tsv"),
    "catalog": Path("tools/build/asset-catalog.tsv"),
}
CHECKS = ["input", "eligibility", "roundTrip", "preservation", "rawImmutable", "publication"]
REJECTION = "unsupported table header: expected static-visual-manifest-v1"


class WorkflowLoader(yaml.BaseLoader):
    def construct_mapping(self, node, deep=False):
        mapping = super().construct_mapping(node, deep=deep)
        assert len(mapping) == len(node.value), "duplicate YAML key"
        return mapping


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True)


def read_workflow(name, job):
    path = f".github/workflows/{name}.yml"
    current = yaml.load(Path(path).read_text(), Loader=WorkflowLoader)
    baseline = yaml.load(git("show", f"HEAD:{path}"), Loader=WorkflowLoader)
    steps = current["jobs"][job]["steps"]
    baseline_steps = baseline["jobs"][job]["steps"]
    start = steps.index({"run": PREFIX[0]})
    boundary = start + len(PREFIX)
    assert steps[start:boundary] == [{"run": command} for command in PREFIX]
    assert steps[boundary] == REPORT_STEP
    del steps[boundary]
    assert current == baseline
    assert steps[boundary:] == baseline_steps[boundary:]
    for step in steps:
        if "run" in step:
            subprocess.run(["bash", "--noprofile", "--norc", "-n"], input=step["run"],
                           text=True, check=True)
    return [step["run"] for step in steps[start:boundary]]


def prepare_copy(copy):
    tracked = git("ls-files", "-z", "--", "src", "world", "tests", "scripts",
                  "package.json", "package-lock.json", "*.project.json", "rokit.toml",
                  "tsconfig*.json", "eslint.config.mjs", ".dependency-cruiser.cjs",
                  ".gitignore", "wally.toml", "wally.lock").strip("\0").split("\0")
    approved = (ARTIFACTS / "approved-inputs.sha256").read_text().splitlines()
    tools = [line.split()[1] for line in approved if line.split()[1].startswith("tools/build/")]
    for relative in tracked + tools:
        target = copy / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT / relative, target)
    shutil.copytree(ROOT / "node_modules", copy / "node_modules", symlinks=True)


def run_command(command, directory, log):
    process = subprocess.run(command, cwd=directory, text=True,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    log.write_text(process.stdout + f"\nExit {process.returncode}\n")
    return process.returncode, process.stdout


def run_prefix(prefix, directory, log_dir):
    log_dir.mkdir()
    marker = log_dir / "sentinel"
    outcomes = {}
    for index, command in enumerate(prefix, 1):
        shell = ["bash", "--noprofile", "--norc", "-e", "-o", "pipefail", "-c"]
        code, output = run_command(shell + [command], directory, log_dir / f"{index}.log")
        outcomes[command] = code
        if code:
            return code, outcomes, int(marker.exists()), output
    code, output = run_command(
        ["bash", "--noprofile", "--norc", "-e", "-c", 'printf "reached\\n" >> "$1"',
         "sentinel", str(marker)], directory, log_dir / "sentinel.log",
    )
    return code, outcomes, len(marker.read_text().splitlines()), output


def fingerprint(path):
    contents = path.read_bytes()
    return {"bytes": len(contents), "sha256": hashlib.sha256(contents).hexdigest()}


def preserve(directory, phase):
    snapshot = directory / "dist/evidence" / phase
    snapshot.mkdir(parents=True)
    details = {}
    for name, relative in FILES.items():
        target = snapshot / (name + relative.suffix)
        shutil.copy2(directory / relative, target)
        details[name] = {"path": str(target.relative_to(ROOT)), **fingerprint(target)}
    return details


def validate_success(report, saved, revision):
    assert report["version"] == 1 and report["mode"] == "apply"
    assert report["result"] == "no_candidates"
    assert report["counts"] == dict.fromkeys(["candidates", "accepted", "skipped", "rejected"], 0)
    assert report["validation"] == dict.fromkeys(CHECKS, "passed")
    provenance = report["provenance"]
    assert provenance["sourceRevision"] == revision
    assert provenance["rawBytes"] == saved["raw"]["bytes"]
    for name in ["raw", "manifest", "catalog"]:
        assert provenance[name + "Sha256"] == saved[name]["sha256"]
    for key in ("bytes", "sha256"):
        assert report["after"][key] == saved["final"][key] == saved["raw"][key]


def report_identity(path):
    entry = path.stat()
    return entry.st_dev, entry.st_ino


def exercise(prefix, directory, revision):
    directory.mkdir()
    prepare_copy(directory)
    manifest = directory / FILES["manifest"]
    report_path = directory / FILES["report"]
    valid = manifest.read_bytes()
    assert valid == b"static-visual-manifest-v1\n"
    results = {}
    previous = None
    for phase in ("control", "invalid", "recovery"):
        if phase != "control":
            manifest.write_bytes(valid if phase == "recovery" else b"static-visual-manifest-v99\n")
        code, steps, hits, output = run_prefix(prefix, directory, directory / phase)
        report = json.loads(report_path.read_text())
        identity = report_identity(report_path)
        assert previous != identity, "stale machine report"
        previous = identity
        saved = preserve(directory, phase)
        hold = results.get("control", {}).get("files", {})
        if phase == "invalid":
            assert code == 1 and steps == dict(zip(PREFIX[:2], (0, 1))) and hits == 0
            assert REJECTION in output
            assert report["mode"] == "apply" and report["result"] == "rejected"
            assert report["validation"] == dict.fromkeys(CHECKS, "not_run") | {
                "input": "passed", "eligibility": "failed",
            }
            assert report["error"] == REJECTION
            assert report["provenance"]["sourceRevision"] == revision
            assert report["provenance"]["rawSha256"] == saved["raw"]["sha256"]
            assert report["provenance"]["rawBytes"] == saved["raw"]["bytes"]
            assert saved["final"]["sha256"] == hold["final"]["sha256"]
            assert saved["catalog"]["sha256"] == hold["catalog"]["sha256"]
            assert saved["report"]["sha256"] != hold["report"]["sha256"]
            probe = directory / "dist/negative-probe"
            probe.mkdir()
            probe_final, probe_report = probe / "prior.rbxl", probe / "prior.json"
            shutil.copy2(ROOT / hold["final"]["path"], probe_final)
            shutil.copy2(ROOT / hold["report"]["path"], probe_report)
            probe_previous = report_identity(probe_report)
            apply_exit, apply_output = run_command(
                ["lune", "run", "tools/build/place-audit.luau", "apply", str(FILES["raw"]),
                 str(probe_final), str(probe_report), str(FILES["manifest"]), str(FILES["catalog"]),
                 revision], directory, directory / "invalid/apply-probe.log",
            )
            assert apply_exit == 1 and REJECTION in apply_output
            assert report_identity(probe_report) != probe_previous
            assert json.loads(probe_report.read_text()) == report
            assert fingerprint(probe_final)["sha256"] == hold["final"]["sha256"]
        else:
            assert code == 0 and steps == dict.fromkeys(PREFIX, 0) and hits == 1
            validate_success(report, saved, revision)
        results[phase] = {
            "prefix_exit": code, "steps": steps, "sentinel_hits": hits,
            "report_identity": list(identity), "result": report["result"],
            "validation": report["validation"], "files": saved,
        }
        if phase == "invalid":
            results[phase].update({
                "reason": report["error"], "direct_apply_exit": apply_exit,
                "prior_final_preserved": True, "catalog_unchanged": True,
            })
    return results


def main():
    assert not sys.flags.optimize, "run with Python assertions enabled"
    assert len(sys.argv) == 2
    output = (ROOT / sys.argv[1]).resolve()
    assert output.is_relative_to(ROOT / "dist")
    revision = git("rev-parse", "HEAD").strip()
    check_build = read_workflow("build", "build-place")
    check_release = read_workflow("release", "release-place")
    assert git("diff", "HEAD", "--", ".github/workflows/commit-validation.yml") == ""
    assert git("diff", "HEAD", "--", ".githooks", "rokit.toml", "package-lock.json") == ""
    scripts = json.loads(Path("package.json").read_text())["scripts"]
    for name in ("build", "build:validate", "build:fixture", "test:place"):
        subprocess.run(["sh", "-n", "-c", scripts[name]], check=True)
    print("PASS workflow YAML, Bash and npm-shell syntax, order and baseline parity", file=sys.stderr)
    result = {
        "revision": revision,
        "workflow_syntax_and_baseline_comparison": "passed",
        "build": exercise(check_build, output / "build", revision),
        "release": exercise(check_release, output / "release", revision),
    }
    print(json.dumps(result, indent=2))
    print("PASS both real prefixes blocked the invalid manifest and recovered", file=sys.stderr)


if __name__ == "__main__":
    main()
