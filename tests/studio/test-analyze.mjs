import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { analyze, nearestRanks } from "./analyze.mjs";

const [profile, file, mode] = process.argv.slice(2);
const log = readFileSync(file, "utf8");
const expected = {
  id: "synthetic-" + profile,
  placeSha256: "a".repeat(64),
  sourceSha256: "b".repeat(64),
  source: "synthetic",
  profile,
  observer: mode !== "off",
};
const result = analyze(log, expected);
if (mode === "off") {
  assert.equal(result.result, "unmeasured");
  assert.equal(result.reason, "observer-off control");
  assert.equal(result.capture.renderRows, 0);
  assert.equal(result.capture.witnessRows, 0);
  assert.equal(result.diagnostics, undefined);
  assert.equal(analyze(log, { ...expected, observer: true }).reason, "run provenance mismatch");
  console.log("PASS observer-off route and export remain unmeasured");
  process.exit(0);
}
assert.equal(result.result, "diagnostic", result.reason);
assert.equal(result.qualification, "unmeasured");
assert.match(result.reason, /common-mode/);
assert.equal(result.measured, undefined);
const { measured, warmup, early, late } = result.diagnostics;
assert(measured.elapsed >= (profile === "sustained" ? 900 : 45));
assert(measured.active.count + measured.waiting.count === measured.all.count);
assert(measured.callbackSeconds > measured.elapsed - 0.02);
assert.equal(measured.all.maxMs, Number(readFileSync("tests/studio/long-interval-seconds.txt")) * 1000);
assert.equal(measured.all.p50Ms, 1000 / 60);
assert.equal(measured.all.p95Ms, 1000 / 60);
assert.equal(measured.all.p99Ms, 1000 / 60);
assert(result.stock.skippedRevisions > 0);
assert(measured.byPhase.harvest_settle.count > 0 && measured.byPhase.deposit_settle.count > 0);
assert.deepEqual(nearestRanks(Array.from({ length: 100 }, (_, index) => (100 - index) / 1000)),
  { count: 100, p50Ms: 50, p95Ms: 95, p99Ms: 99, maxMs: 100 });
if (profile === "sustained") {
  assert(warmup.elapsed >= 180 && early.laps >= 2 && late.laps >= 2);
  assert.equal(late.all.maxMs, measured.all.maxMs);
  assert.equal(early.all.maxMs, 1000 / 60);
}

const lines = log.trimEnd().split("\n");
const firstRender = lines.findIndex((line) => line.includes(" RENDER "));
const firstWitness = lines.findIndex((line) => line.includes(" WITNESS "));
function resign(line, edit) {
  const [prefix, id, sequence, , kind, ...parts] = line.split(" ");
  const payload = edit(parts.join(" "));
  const content = `${id} ${sequence} ${kind} ${payload}`;
  const hash = createHash("sha256").update(content).digest("hex");
  return `${prefix} ${id} ${sequence} ${hash} ${kind} ${payload}`;
}
function replaceLine(index, edit) {
  const copy = lines.slice();
  copy[index] = resign(copy[index], edit);
  return copy.join("\n");
}
function changeHead(fields) {
  return replaceLine(0, (body) => JSON.stringify({ ...JSON.parse(body), ...fields }));
}
function changeRow(chunk, rowIndex, field, value) {
  return replaceLine(chunk, (body) => {
    const rows = body.slice(2).split(";");
    const fields = rows[rowIndex].split(",");
    fields[field] = value;
    rows[rowIndex] = fields.join(",");
    return "1 " + rows.join(";");
  });
}
function rejected(label, input, message, identity = expected) {
  const response = analyze(input, identity);
  assert.equal(response.result, "unmeasured", label);
  assert.match(response.reason, message, label);
  assert.equal(response.diagnostics, undefined, label);
}

rejected("incomplete export", lines.slice(0, -1).join("\n"), /end record/i);
rejected("missing export chunk", lines.filter((_, i) => i !== firstRender).join("\n"), /sequence/i);
rejected("order", [lines[0], lines[2], lines[1], ...lines.slice(3)].join("\n"), /sequence/i);
rejected("bad checksum", log.replace(" HEAD ", " HEdD "), /checksum/i);
rejected("duplicate export", log + lines[0], /sequence/i);
rejected("wrong place", log, /provenance/i, { ...expected, placeSha256: "c".repeat(64) });
rejected("wrong source", log, /provenance/i, { ...expected, sourceSha256: "c".repeat(64) });
rejected("non-seconds", changeHead({ units: "ms" }), /units/i);
rejected("overflow", changeHead({ status: "frame-overflow" }), /frame-overflow/);
rejected("cancelled", changeHead({ status: "cancelled" }), /cancelled/);
rejected("wrong count", changeHead({ renders: 8 }), /count/i);
rejected("terminal gap", changeHead({ elapsed: result.capture.elapsed + 0.8 }), /boundary/i);
rejected("missing phase", replaceLine(2, (body) => JSON.stringify({ ...JSON.parse(body), phase: "exit" })), /phase/i);
rejected("wrong marker row", replaceLine(2, (body) => JSON.stringify({ ...JSON.parse(body), row: 0 })), /anchor/i);
rejected("missing readiness", replaceLine(1, (body) => JSON.stringify({ ...JSON.parse(body), cut: 3 })), /readiness/i);
rejected("wrong gate waypoint", replaceLine(2, (body) => JSON.stringify({ ...JSON.parse(body), x: -15 })), /waypoint/i);
rejected("wrong mode", log, /provenance/i, { ...expected, observer: false });
rejected("wrong source kind", log, /provenance/i, { ...expected, source: "studio" });
rejected("wrong profile", log, /provenance/i, { ...expected, profile: profile === "short" ? "sustained" : "short" });
rejected("mixed run", log + lines[0].replace(expected.id, "unrelated-run"), /foreign run/i);
rejected("unsupported prior schema", log.replaceAll("FARMBENCH3", "FARMBENCH1"), /unsupported export/i);
rejected("clock source", changeHead({ clock: "wall-clock" }), /clock/i);
rejected("missing context", changeHead({ graphicsSetting: null }), /context/i);
rejected("observer contamination", changeHead({ observer: false }), /contains timing/i,
  { ...expected, observer: false });
rejected("duplicate callback clock", changeRow(firstRender, 2, 1, "0.033333333333333333"), /clock disagreement/i);
rejected("clock jump", changeRow(firstRender, 2, 1, "0.6"), /clock disagreement/i);
rejected("witness clock jump", changeRow(firstWitness, 2, 1, "0.6"), /clock disagreement/i);
rejected("equal counts with different deltas", changeRow(firstWitness, 2, 0, "0.018"), /pairing disagreement/i);
const skewedWitness = replaceLine(firstWitness, (body) => {
  const rows = body.slice(2).split(";");
  return "1 " + rows.map((row, index) => {
    const [dt, clock] = row.split(",");
    return dt + "," + (Number(clock) + Math.max(0, 0.0041 - 0.001 * index));
  }).join(";");
});
rejected("equal counts with different callback times", skewedWitness, /pairing disagreement/i);
rejected("invalid dt", changeRow(firstRender, 2, 0, "NaN"), /invalid render/i);
rejected("infinite dt", changeRow(firstRender, 2, 0, "Infinity"), /invalid render/i);
rejected("invalid initial dt above duration cap", changeRow(firstRender, 0, 0, "1300"), /invalid render/i);
rejected("zero dt", changeRow(firstRender, 2, 0, "0"), /invalid render/i);
rejected("scaled dt", changeRow(firstRender, 2, 0, "16.67"), /clock disagreement/i);

console.log(`PASS ${profile} diagnostic timing, nearest ranks, retained stall, and re-digested rejection cases`);
