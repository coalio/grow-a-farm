import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";

// Interim Conventional Commits policy. Reconcile with the reference repository
// when its exact standard becomes accessible.
const HEADER = /^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(?:\([a-z0-9][a-z0-9._/-]*\))?!?: \S.*$/;
const ZERO = /^0+$/;

function valid(message) {
  return HEADER.test(message.split(/\r?\n/, 1)[0]);
}

function verify(message, label) {
  if (valid(message)) return true;
  console.error("Invalid Conventional Commit (" + label + "): " + message.split(/\r?\n/, 1)[0]);
  console.error("Expected type(scope): description, e.g. feat(ui): add inventory panel");
  return false;
}

function git(...args) {
  return execFileSync("git", args, { encoding: "utf8", maxBuffer: 32 * 1024 * 1024 });
}

function exists(ref) {
  return ref && !ZERO.test(ref) &&
    spawnSync("git", ["cat-file", "-e", ref + "^{commit}"], { stdio: "ignore" }).status === 0;
}

function verifyRange(head, base) {
  if (!head || ZERO.test(head)) return true;
  const revisions = exists(base) ? [head, "^" + base] : [head];
  const commits = git("rev-list", ...revisions).split(/\r?\n/).filter(Boolean);
  let pass = true;
  for (const sha of commits) {
    if (!verify(git("show", "-s", "--format=%B", sha), sha)) pass = false;
  }
  console.log("Validated " + commits.length + " commit(s).");
  return pass;
}

function verifyPush() {
  let pass = true;
  const lines = readFileSync(0, "utf8").trim().split(/\r?\n/).filter(Boolean);
  for (const line of lines) {
    const [localRef, localSha, remoteRef, remoteSha] = line.split(/\s+/);
    if (!remoteRef.startsWith("refs/heads/") || ZERO.test(localSha)) continue;
    if (!verifyRange(localSha, remoteSha)) pass = false;
  }
  return pass;
}

function verifyAction() {
  const event = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, "utf8"));
  if (process.env.GITHUB_EVENT_NAME === "pull_request") {
    const pr = event.pull_request;
    const commitsPass = verifyRange(pr.head.sha, pr.base.sha);
    const titlePass = verify(pr.title, "PR title");
    return commitsPass && titlePass;
  }
  if (process.env.GITHUB_EVENT_NAME === "push") {
    return verifyRange(event.after, event.before);
  }
  throw new Error("Unsupported commit validation event: " + process.env.GITHUB_EVENT_NAME);
}

function selfTest() {
  for (const message of [
    "feat(ui): add inventory panel",
    "fix: resolve startup error",
    "refactor(server)!: change persistence API\n\nBREAKING CHANGE: API changed",
    "chore(release): publish v1.2.0",
  ]) assert.equal(valid(message), true, message);
  for (const message of [
    "update things",
    "feat: ",
    "Feature(ui): add panel",
    "feat(ui) add panel",
    "Merge pull request #7",
    "fix:missing space",
    "foo: unknown type",
  ]) assert.equal(valid(message), false, message);
  console.log("Conventional Commit validator self-test passed.");
  return true;
}

const [mode, first, second] = process.argv.slice(2);
let pass;
switch (mode) {
  case "--message-file": pass = verify(readFileSync(first, "utf8"), first); break;
  case "--range": pass = verifyRange(first, second); break;
  case "--push-stdin": pass = verifyPush(); break;
  case "--github": pass = verifyAction(); break;
  case "--self-test": pass = selfTest(); break;
  default: throw new Error("Specify --message-file, --range, --push-stdin, --github, or --self-test.");
}
if (!pass) process.exitCode = 1;
