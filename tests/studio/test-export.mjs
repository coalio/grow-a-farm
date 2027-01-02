import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { analyze, readExport } from "./analyze.mjs";

const [path, id, placeSha256, sourceSha256, output, profile = "short", scenario = "on"] = process.argv.slice(2);
const prefix = "2027-01-01T10:06:03.819Z,182.819290,2b84,6,Info [FLog::CreatorOutput] ";
const expected = { id, placeSha256, sourceSha256, source: scenario === "widths" ? "synthetic" : "studio",
  profile, observer: scenario !== "off" };
const raw = readFileSync(path, "utf8");
const lines = raw.trimEnd().split("\n");
const disk = lines.map((line) => Buffer.from(prefix + line).subarray(0, 1022).toString("utf8")).join("\r\n") + "\r\n";
const report = analyze(disk, expected);
const rawReport = analyze(raw, expected);
const maxMessageBytes = lines.reduce((max, line) => Math.max(max, Buffer.byteLength(line)), 0);
const bytes = Buffer.byteLength(disk);
assert.match(disk.split("\r\n").at(-2), / END /, "END survived the disk sink");
if (output) writeFileSync(output, disk);
console.log(JSON.stringify({ model: "0350 byte-clipped sink", scenario, profile, records: lines.length,
  clipped: lines.filter((line) => Buffer.byteLength(prefix + line) > 1022).length,
  maxMessageBytes, bytes, status: report.header?.status, renderRows: report.capture?.renderRows ?? report.parsed?.renders,
  witnessRows: report.capture?.witnessRows ?? report.parsed?.witnesses, result: report.result, reason: report.reason }));

const reason = { widths: "capture status frame-overflow", off: "observer-off control",
  cancelled: "capture status cancelled", error: "capture status error", on: rawReport.reason }[scenario];
assert.equal(rawReport.result, scenario === "on" ? "diagnostic" : "unmeasured", rawReport.reason);
assert.equal(report.reason, reason);
assert.deepEqual(report, rawReport);
assert(maxMessageBytes <= 896);
const data = readExport(disk, expected);

if (scenario === "widths") {
  const capacity = profile === "short" ? 24_000 : 288_000;
  assert.equal(data.renders.length, capacity);
  assert.equal(data.witnesses.length, capacity);
  for (let i = 0; i < capacity; i++) {
    assert.equal(data.renders[i][0], Number.MIN_VALUE);
    assert.equal(data.witnesses[i][0], Math.fround(2 ** -149));
    assert.equal(data.renders[i][1], Number.MIN_VALUE * (i + 1));
    assert.equal(data.witnesses[i][1], data.renders[i][1]);
  }
  assert.equal(data.header.detail, "\0\x01\n\\\"🙂".repeat(60));
  assert.equal(data.header.engineVersion, "\x01".repeat(128));
  assert.equal(data.header.viewport, "界".repeat(128));
  assert.equal(data.header.graphicsSetting, "\0".repeat(128));
  assert.equal(data.markers.length, 1024);
  assert.equal(data.markers[1023].stock.stored, Number.MAX_SAFE_INTEGER);
  assert.equal(data.markers[1023].z, -1.1111111111111112e-123);

  // Even at maximum ID/sequence/offset widths, 15 widest valid text rows fit.
  const envelope = Buffer.byteLength(`FARMBENCH3 ${id} 99999 ${"c".repeat(64)} WITNESS 288000 `);
  assert(envelope + 15 * 48 <= 896);
  const recordBound = 2 * Math.ceil(capacity / 15) + 1024 + 12 + 1;
  assert(lines.length <= recordBound && recordBound < 40_000);
  assert(recordBound * 1024 <= 40 * 1024 * 1024);
  assert(bytes <= recordBound * 1024);
}

const physical = disk.split("\r\n").slice(0, -1);
function reject(input, reason) {
  const verdict = analyze(input, expected);
  assert.equal(verdict.result, "unmeasured");
  assert.match(verdict.reason, reason);
  assert.equal(verdict.diagnostics, undefined);
}
function editLine(index, edit) {
  return physical.map((line, i) => i === index ? edit(line) : line).join("\r\n");
}
function sign(sequence, kind, payload) {
  const content = `${id} ${sequence} ${kind} ${payload}`;
  const hash = createHash("sha256").update(content).digest("hex");
  return `${prefix}FARMBENCH3 ${id} ${sequence} ${hash} ${kind} ${payload}`;
}
for (const kind of ["HEAD", "META", "MARK", "RENDER", "WITNESS", "END"]) {
  const index = physical.findIndex((line) => line.slice(prefix.length).split(" ", 6)[4] === kind);
  if (index < 0) continue;
  reject(editLine(index, (line) => Buffer.from(line).subarray(0, -1).toString("utf8")), /checksum mismatch/);
  if (index > 0 && kind !== "END") {
    reject(physical.filter((_, i) => i !== index).join("\r\n"), /sequence/);
  }
}
reject(disk + physical[0], /sequence/);
reject(disk + prefix + "FARMBENCH3", /unsupported export format/);
const render = physical.findIndex((line) => line.slice(prefix.length).split(" ", 6)[4] === "RENDER");
if (render >= 0) {
  reject(editLine(render, () => sign(render + 1, "RENDER", "2 1,1")), /chunk index/);
  reject(editLine(render, () => sign(render + 1, "RENDER", "1 1,1e999")), /invalid render/);
  reject(editLine(render, () => sign(render + 1, "RENDER", "1 " + "1,1;".repeat(24) + "1,1")), /row count/);
  reject(editLine(render, () => sign(render + 1, "RENDER", "1 1,1" + " ".repeat(896))), /malformed/);
}
console.log("PASS full prefixed round trip and deterministic interior-loss rejection");
