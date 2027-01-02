import assert from "node:assert/strict";
import { runCli } from "./analyze.mjs";
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

const [fixtures, place, companion] = process.argv.slice(2);
const runId = "11111111-1111-4111-8111-111111111111";
const artifact = (name, side) => join(fixtures, `${name}.${side}.log`);
function verify(client, server, status, reason) {
  let stdout;
  const actual = runCli([client, server, runId, place, companion], (text) => { stdout = text; });
  assert.equal(actual, status, stdout);
  const report = JSON.parse(stdout);
  if (reason) assert.match(report.reason, reason);
  return report;
}
const client = artifact("complete", "client");
const server = artifact("complete", "server");
const report = verify(client, server, 0);
assert.equal(report.result, "diagnostic");
assert.equal(report.alignment.serverPhases, "unavailable");
assert.equal(report.alignment.earlyJoin, "unobserved");
assert.equal(report.client.metrics.dataReceiveKBps.sampledHighWater, 0);
assert.equal(report.client.metrics.pingSeconds.sampledHighWater, 0);
assert.equal(report.server.metrics.pingSeconds.sampledHighWater, 0.008);
assert.equal(report.server.metrics.sceneTriangles.missing["wrong-side"], report.server.count);
assert.equal(report.client.metrics.heartbeatSeconds.missing["wrong-side"], report.client.count);
assert.equal(report.client.metrics.sceneTriangles.sampledHighWater, 1200);
assert.equal(report.server.metrics.movingPrimitives.sampledHighWater, 4);
assert(report.client.phases.some((phase) => phase.name === "regrowth" && phase.samples > 0));
assert(report.server.tailSeconds > 0 || report.server.count > 1);
const gaps = verify(artifact("gaps", "client"), artifact("gaps", "server"), 0);
assert.equal(gaps.client.metrics.sceneDraws.missing["read-error"], gaps.client.count);
assert.equal(gaps.client.metrics.sceneTriangles.missing.unavailable, gaps.client.count);
assert.equal(gaps.client.metrics.sceneDraws.sampledHighWater, null);
assert(gaps.client.gaps.some((gap) => gap.to - gap.from > 3));

for (const [name, reason] of [
  ["cancelled", /cancelled/], ["missing-client", /missing end record/],
  ["route-fault", /fault/], ["timeout", /fault/], ["late-schedule", /timeout/], ["release-fault", /fault/],
  ["export-fault", /missing end record/], ["server-abort", /cancelled/], ["departure", /fault/],
]) {
  verify(artifact(name, "client"), artifact(name, "server"), 1, reason);
}
verify(server, client, 1, /side/);
verify(artifact("export-retry", "client"), artifact("export-retry", "server"), 0);

const lines = readFileSync(client, "utf8").trimEnd().split("\n");
const row = lines.findIndex((line) => line.includes(" ROW "));
const phase = lines.findIndex((line) => line.includes(" PHASE "));
const end = lines.findIndex((line) => line.includes(" END "));
function mutate(name, change, reason) {
  const fixture = artifact(name, "client");
  const mutated = [...lines];
  change(mutated);
  writeFileSync(fixture, mutated.join("\n") + "\n");
  return verify(fixture, server, reason ? 1 : 0, reason);
}
function replace(lines, index, change) {
  const [, id, side, sequence, kind, encoded] =
    /^FARMSTATS1 (\S+) (\S+) (\d+) [a-f0-9]+ (\w+) (.+)$/.exec(lines[index]);
  const json = JSON.stringify(change(JSON.parse(encoded)));
  const hash = createHash("sha256").update(`${id} ${side} ${sequence} ${kind} ${json}`).digest("hex");
  lines[index] = `FARMSTATS1 ${id} ${side} ${sequence} ${hash} ${kind} ${json}`;
}
mutate("prefix", (rows) => rows.forEach((line, i) => { rows[i] = "P".repeat(70) + line + "\r"; }));
for (const [kind, index] of [["HEAD", 0], ["PHASE", phase], ["ROW", row], ["END", end]]) {
  mutate(`clip-${kind}`, (rows) => { rows[index] = rows[index].slice(0, -1); }, /checksum/);
}
mutate("drop-row", (rows) => { rows.splice(row, 1); }, /sequence/);
mutate("duplicate-row", (rows) => { rows.splice(row, 0, rows[row]); }, /sequence/);
mutate("mixed-attempts", (rows) => { rows.push(...lines); }, /sequence|receipt/);
mutate("wrong-build", (rows) => replace(rows, 0, (head) => ({ ...head, placeSha256: "0".repeat(64) })), /provenance/);
mutate("wrong-variant", (rows) => replace(rows, 0, (head) => ({ ...head, variant: "short-off" })), /provenance/);
mutate("wrong-companion", (rows) => replace(rows, 0, (head) => ({ ...head, sourceSha256: "0".repeat(64) })), /provenance/);
mutate("wrong-receipt", (rows) => {
  const receipt = "33333333-3333-4333-8333-333333333333";
  replace(rows, 0, (head) => ({ ...head, receipt }));
  replace(rows, end, (footer) => ({ ...footer, receipt }));
}, /cross-side.*receipt/);
mutate("missing-receipt", (rows) => { rows.pop(); }, /missing export receipt/);
mutate("bad-count", (rows) => replace(rows, end, (footer) => ({ ...footer, count: 0 })), /counts/);
mutate("bad-phase", (rows) => replace(rows, phase, ([lap, , time]) => [lap, "hold", time]), /phase order/);
mutate("negative", (rows) => replace(rows, row, (value) => { value[2] = -1; return value; }), /metric/);
mutate("wrong-side-field", (rows) => replace(rows, row, (value) => { value[9] = 0; return value; }), /metric/);
mutate("stale-clock", (rows) => replace(rows, row + 1, (value) => { value[0] = 0; return value; }), /sample clock/);
mutate("oversize-record", (rows) => { rows[row] += " ".repeat(896); }, /message budget/);
mutate("oversize-file", (rows) => { rows.push(" ".repeat(256 * 1024)); }, /input budget/);
const crossing = mutate("phase-boundary", (rows) => {
  replace(rows, phase, ([lap, name]) => [lap, name, 0.005]);
  replace(rows, row, (value) => { value[1] = 0.01; return value; });
});
assert(crossing.client.unassignedRows >= 1);
console.log("PASS resource CLI, paired provenance, coverage, malformed records and missing-side cases");
