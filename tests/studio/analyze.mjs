import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync, statSync } from "node:fs";
import { pathToFileURL } from "node:url";

const currentFormat = "FARMBENCH3";
const legacyFormat = "FARMBENCH2";
const messageLimit = 896;
const headerLimit = 8_192;
const recordLimit = 40_000;
const phases = [
  "approach", "harvest", "harvest_settle", "exit", "off_pad", "deposit",
  "deposit_settle", "hold", "return", "regrowth", "lap_end",
];
const waiting = new Set(["off_pad", "hold", "regrowth"]);
const waypoints = [
  [0, 0], [-18, 0], [-36, 0], [-36, 0], [-13.5, 0], [-13.5, 0],
  [-13.5, 9], [-13.5, 9], [-13.5, 9], [0, 0], [0, 0],
];
const digest = /^[a-f0-9]{64}$/;
const runId = /^[\w-]{1,64}$/;
const frameLimit = 288_000;
const markerLimit = 1_024;
const exportLimit = 40 * 1024 * 1024;
const epsilon = 1e-6;

function integer(value, max = Number.MAX_SAFE_INTEGER) {
  return Number.isSafeInteger(value) && value >= 0 && value <= max;
}

function validStock(stock) {
  return stock && integer(stock.revision) && integer(stock.carried) && integer(stock.stored) &&
    ["snapshot", "harvest", "deposit"].includes(stock.action) &&
    (stock.revision !== 0 || stock.action === "snapshot");
}

export function readExport(text, expected, data = { header: null, markers: [], renders: [], witnesses: [] }) {
  assert(runId.test(expected.id) && digest.test(expected.placeSha256) && digest.test(expected.sourceSha256),
    "expected run ID and exact place/source SHA-256 are required");
  assert(["studio", "synthetic"].includes(expected.source) && ["short", "sustained"].includes(expected.profile) &&
    typeof expected.observer === "boolean", "expected source, profile and observer mode are required");
  assert(Buffer.byteLength(text) <= exportLimit, "export exceeds input limit");
  let format, ended = false;
  let sequence = 0;
  let headerBytes = 0;
  const headerParts = [];

  function parseHeader() {
    const header = JSON.parse(headerParts.join(""));
    data.header = header;
    assert(header.id === expected.id && header.placeSha256 === expected.placeSha256 &&
      header.sourceSha256 === expected.sourceSha256 && header.source === expected.source &&
      header.profile === expected.profile && header.observer === expected.observer, "run provenance mismatch");
    assert(header.units === "seconds" && header.clock === "os.clock-offset", "unsupported timing units or clock");
    const capacity = header.profile === "short" ? 24_000 : frameLimit;
    const duration = header.profile === "short" ? 100 : 1200;
    assert(integer(header.renders, capacity) && integer(header.witnesses, capacity) &&
      integer(header.markers, markerLimit) && Number.isFinite(header.elapsed) && header.elapsed >= 0 &&
      (header.status !== "complete" || header.elapsed <= duration), "invalid declared counts or elapsed");
  }

  for (const line of text.split(/\r?\n/)) {
    const token = /FARMBENCH\d+\b/.exec(line);
    if (!token) continue;
    const marker = token[0];
    const prefix = `${marker} ${expected.id} `;
    assert((marker === currentFormat || marker === legacyFormat) && (!format || format === marker) &&
      line.startsWith(prefix, token.index), "foreign run or unsupported export format");
    format = marker;
    const record = line.slice(token.index + prefix.length);
    const match = /^(\d+) ([a-f0-9]{64}) (\w+) ([^\r\n]+)$/.exec(record);
    assert(match && (format === currentFormat
      ? Buffer.byteLength(line.slice(token.index)) <= messageLimit && sequence < recordLimit
      : record.length <= 3_000), "malformed or truncated export record");
    const [, index, hash, kind, payload] = match;
    sequence++;
    assert(!ended && index === String(sequence), "export sequence missing, repeated or out of order");
    if (sequence > 1 && kind !== "META" && !data.header) parseHeader();
    const content = `${expected.id} ${index} ${kind} ${payload}`;
    assert(createHash("sha256").update(content).digest("hex") === hash, "record checksum mismatch");
    if (sequence === 1 || kind === "META") {
      if (sequence === 1) assert.equal(kind, "HEAD", "missing header record");
      else assert(format === currentFormat && !data.header, "metadata record out of order");
      headerBytes += Buffer.byteLength(payload);
      assert(headerBytes <= headerLimit, "export metadata exceeds budget");
      headerParts.push(payload);
      if (format === legacyFormat) parseHeader();
    } else if (kind === "MARK") {
      assert(data.renders.length === 0 && data.witnesses.length === 0 &&
        data.markers.length < data.header.markers, "marker count or order mismatch");
      data.markers.push(JSON.parse(payload));
    } else if (kind === "RENDER" || kind === "WITNESS") {
      const key = kind === "RENDER" ? "renders" : "witnesses";
      assert(data.markers.length === data.header.markers &&
        (kind === "RENDER" ? data.witnesses.length === 0 : data.renders.length === data.header.renders),
      "render stream order mismatch");
      readRows(payload, data[key], data.header[key]);
    } else {
      assert.equal(kind, "END", "unknown export record");
      const footer = JSON.parse(payload);
      for (const key of ["renders", "witnesses", "markers"]) {
        assert(data[key].length === footer[key] && footer[key] === data.header[key], "export counts do not match");
      }
      ended = true;
    }
  }
  assert(ended, "missing end record");
  return data;
}

function readRows(payload, stream, declared) {
  const split = payload.indexOf(" ");
  assert(split > 0 && payload.slice(0, split) === String(stream.length + 1), "render chunk index mismatch");
  const rows = payload.slice(split + 1).split(";");
  assert(rows.length <= 24 && stream.length + rows.length <= declared, "row count exceeds declaration");
  for (const row of rows) {
    const fields = row.split(",");
    assert(fields.length === 2 && fields.every((field) => /^\d+(?:\.\d+)?(?:e[+-]?\d+)?$/i.test(field)),
      "invalid render fields");
    const values = fields.map(Number);
    assert(values.every(Number.isFinite), "invalid render interval or clock");
    stream.push(values);
  }
}

function validateClock(stream, elapsed, durationLimit) {
  assert(stream.length > 1, "insufficient render rows");
  let covered = 0;
  for (let i = 0; i < stream.length; i++) {
    const [dt, clock] = stream[i];
    assert(Number.isFinite(dt) && dt > 0 && dt <= durationLimit && Number.isFinite(clock) && clock >= 0,
      "invalid render interval or clock");
    if (i === 0) continue;
    const clockGap = clock - stream[i - 1][1];
    assert(clockGap > 0 && Math.abs(clockGap - dt) <= Math.max(0.004, 0.2 * Math.max(clockGap, dt)),
      "render clock disagreement");
    covered += dt;
  }
  const [firstDt, firstClock] = stream[0];
  const [lastDt, lastClock] = stream.at(-1);
  assert(firstClock <= Math.max(0.05, 1.75 * firstDt) &&
    elapsed >= lastClock && elapsed - lastClock <= Math.max(0.05, 1.75 * lastDt),
  "capture boundary gap");
  const clockSpan = lastClock - firstClock;
  assert(Math.abs(covered - clockSpan) <= Math.max(0.05, clockSpan * 0.01),
    "aggregate render clock disagreement");
  return covered;
}

function validateWitness(renders, witnesses, { elapsed, profile }) {
  assert(renders.length === witnesses.length, "independent render delivery counts disagree");
  const durationLimit = profile === "short" ? 100 : 1200;
  const covered = validateClock(renders, elapsed, durationLimit);
  validateClock(witnesses, elapsed, durationLimit);
  for (let i = 0; i < renders.length; i++) {
    const [dt, clock] = renders[i];
    const [witnessDt, witnessClock] = witnesses[i];
    const separation = Math.min(
      clock - (renders[i - 1]?.[1] ?? -Infinity), (renders[i + 1]?.[1] ?? Infinity) - clock,
      witnessClock - (witnesses[i - 1]?.[1] ?? -Infinity), (witnesses[i + 1]?.[1] ?? Infinity) - witnessClock,
    );
    const skew = Math.abs(clock - witnessClock);
    assert(skew <= 0.004 && skew < separation / 2 && Math.abs(dt - witnessDt) <= dt * 1e-7,
      "render and witness pairing disagreement");
  }
  return covered;
}

function validateLaps(markers, renders, header) {
  assert(markers.length > 0 && markers.length % phases.length === 0, "incomplete lap/phase count");
  const laps = [];
  let elapsed = 0;
  let row = 0;
  let previousStock;
  let skippedRevisions = 0;
  for (let i = 0; i < markers.length; i += phases.length) {
    const lap = markers.slice(i, i + phases.length);
    const start = lap[0];
    for (const [phaseIndex, mark] of lap.entries()) {
      assert(mark.lap === laps.length + 1 && mark.phase === phases[phaseIndex] &&
        mark.window === start.window && ["warmup", "measured"].includes(mark.window), "lap/phase order mismatch");
      assert(Number.isFinite(mark.elapsed) && mark.elapsed >= elapsed && mark.elapsed <= header.elapsed &&
        integer(mark.row, renders.length) && mark.row >= row, "invalid phase anchor");
      const [x, z] = waypoints[phaseIndex];
      const radius = i === 0 && phaseIndex === 0 ? 3 : 1.75;
      assert(Number.isFinite(mark.x) && Number.isFinite(mark.z) &&
        Math.hypot(mark.x - x, mark.z - z) <= radius, "phase waypoint mismatch");
      const previousCallback = renders[mark.row - 1];
      const nextCallback = renders[mark.row];
      assert((!previousCallback || previousCallback[1] <= mark.elapsed + epsilon) &&
        (!nextCallback || nextCallback[1] >= mark.elapsed - epsilon), "phase anchor disagrees with callback clock");
      if (phaseIndex > 0) {
        assert(mark.elapsed > elapsed && (!header.observer || mark.row > row), "phase has no coverage");
      } else if (i > 0) {
        assert(mark.row === row && mark.elapsed - elapsed <= 0.25, "unassigned gap between laps");
      }
      assert(validStock(mark.stock), "invalid or missing observed stock");
      if (previousStock) {
        const delta = mark.stock.revision - previousStock.revision;
        assert(delta >= 0 && mark.stock.stored >= previousStock.stored &&
          (delta !== 0 || (mark.stock.carried === previousStock.carried && mark.stock.stored === previousStock.stored)),
        "observed stock regressed or changed without revision");
        skippedRevisions += Math.max(0, delta - 1);
      }
      previousStock = mark.stock;
      ({ elapsed, row } = mark);
    }
    const [, , harvestSettle, exit, offPad, deposit, depositSettle, hold, returning, , end] = lap;
    assert(start.cut === 0 && end.cut === 0 && integer(exit.cut, 144) && exit.cut > 0,
      "missing observed soil readiness or cut");
    assert(exit.elapsed - harvestSettle.elapsed >= 0.8 - epsilon &&
      deposit.elapsed - offPad.elapsed >= 0.5 - epsilon &&
      hold.elapsed - depositSettle.elapsed >= 1 - epsilon &&
      returning.elapsed - hold.elapsed >= 1 - epsilon && end.elapsed - deposit.elapsed >= 20 - epsilon,
    "required settle, hold or regrowth duration missing");
    assert(start.stock.carried === 0 && exit.stock.carried > 0 &&
      exit.stock.revision > start.stock.revision && deposit.stock.carried >= exit.stock.carried &&
      deposit.stock.stored === start.stock.stored && hold.stock.carried === 0 &&
      hold.stock.action === "deposit" && hold.stock.stored > deposit.stock.stored &&
      hold.stock.revision > deposit.stock.revision && returning.stock.revision === hold.stock.revision &&
      end.stock.revision === hold.stock.revision, "loaded or delivery stock evidence missing");
    laps.push(lap);
  }
  assert(laps[0][0].stock.revision === 0 && laps[0][0].stock.carried === 0 &&
    laps[0][0].stock.stored === 0, "run must begin with observed fresh stock");
  assert(laps[0][0].elapsed <= 2 && (!header.observer || laps[0][0].row > 0) &&
    header.elapsed - markers.at(-1).elapsed <= 0.25, "route boundary gap");
  return { laps, skippedRevisions };
}

function validateWindows(laps, profile) {
  const warmup = [];
  const measured = [];
  for (const lap of laps) {
    const start = lap[0];
    if (start.window === "warmup") {
      assert(profile === "sustained" && measured.length === 0, "unexpected warm-up lap");
      warmup.push(lap);
    } else {
      measured.push(lap);
    }
  }
  function window(lapsInWindow, target) {
    assert(lapsInWindow.length >= 2, "window needs repeated complete laps");
    const start = lapsInWindow[0][0].elapsed;
    assert(lapsInWindow.at(-1).at(-1).elapsed - start >= target, "window ended before target elapsed");
    assert(lapsInWindow.at(-1)[0].elapsed - start < target, "window continued beyond first complete lap at target");
  }
  if (profile === "sustained") window(warmup, 180);
  window(measured, profile === "sustained" ? 900 : 45);
  return { warmup, measured };
}

export function nearestRanks(values) {
  if (!values.length) return null;
  const sorted = values.map((seconds) => seconds * 1000).sort((a, b) => a - b);
  const rank = (p) => sorted[Math.ceil(sorted.length * p) - 1];
  return {
    count: sorted.length, p50Ms: rank(0.5), p95Ms: rank(0.95), p99Ms: rank(0.99), maxMs: sorted.at(-1),
  };
}

function summarize(laps, renders) {
  const first = laps[0][0];
  const last = laps.at(-1).at(-1);
  const all = [];
  const active = [];
  const idle = [];
  const byPhase = Object.fromEntries(phases.slice(0, -1).map((phase) =>
    [phase, { values: [], elapsed: 0, covered: 0 }]));
  let seconds = 0;
  for (const lap of laps) {
    for (let i = 0; i < lap.length - 1; i++) {
      const phase = lap[i].phase;
      const phaseSamples = byPhase[phase];
      phaseSamples.elapsed += lap[i + 1].elapsed - lap[i].elapsed;
      for (let index = lap[i].row; index < lap[i + 1].row; index++) {
        // The first export row has no preceding callback inside the capture.
        if (index === 0) continue;
        const dt = renders[index][0];
        all.push(dt);
        phaseSamples.values.push(dt);
        phaseSamples.covered += dt;
        (waiting.has(phase) ? idle : active).push(dt);
        seconds += dt;
      }
    }
  }
  const elapsed = last.elapsed - first.elapsed;
  const excludedBetweenLaps = last.row - first.row - all.length;
  return {
    elapsed, callbackSeconds: seconds, firstRow: first.row + 1, lastRow: last.row,
    excludedBetweenLaps, laps: laps.length, all: nearestRanks(all), active: nearestRanks(active),
    waiting: nearestRanks(idle),
    byPhase: Object.fromEntries(Object.entries(byPhase).map(([phase, samples]) =>
      [phase, { elapsed: samples.elapsed, callbackSeconds: samples.covered, ...nearestRanks(samples.values) }])),
  };
}

export function analyze(text, expected) {
  const data = { header: null, markers: [], renders: [], witnesses: [] };
  try {
    readExport(text, expected, data);
    const { header, markers, renders, witnesses } = data;
    assert(header.status === "complete", `capture status ${header.status}`);
    assert([header.engineVersion, header.viewport, header.graphicsSetting].every(
      (value) => typeof value === "string" && value.length > 0 && value.length <= 128), "missing capture context");
    assert(header.observer || (renders.length === 0 && witnesses.length === 0 && header.profile === "short"),
      "observer-off control contains timing data or uses an invalid profile");
    const covered = header.observer ? validateWitness(renders, witnesses, header) : 0;
    const { laps, skippedRevisions } = validateLaps(markers, renders, header);
    const { warmup, measured } = validateWindows(laps, header.profile);
    const capture = {
      elapsed: header.elapsed, renderRows: renders.length, witnessRows: witnesses.length, callbackSeconds: covered,
      firstCallbackSeconds: renders[0]?.[1], lastCallbackSeconds: renders.at(-1)?.[1],
      beforeRouteRows: markers[0].row, afterRouteRows: renders.length - markers.at(-1).row,
    };
    const stock = { skippedRevisions, first: markers[0].stock, last: markers.at(-1).stock };
    if (!header.observer) {
      return { result: "unmeasured", reason: "observer-off control", header, capture, stock };
    }
    const measurement = summarize(measured, renders);
    const first = measured[0][0].elapsed;
    const last = measured.at(-1).at(-1).elapsed;
    const third = (last - first) / 3;
    const early = measured.filter((lap) => lap.at(-1).elapsed <= first + third);
    const late = measured.filter((lap) => lap[0].elapsed >= last - third);
    if (header.profile === "sustained") {
      assert(early.length >= 2 && late.length >= 2, "insufficient complete early/late laps");
    }
    return {
      result: "diagnostic", qualification: "unmeasured",
      reason: "public render callbacks cannot exclude common-mode loss or establish engine frame continuity",
      header, capture, stock,
      diagnostics: {
        measured: measurement,
        warmup: warmup.length ? summarize(warmup, renders) : null,
        early: early.length ? summarize(early, renders) : null,
        late: late.length ? summarize(late, renders) : null,
      },
    };
  } catch (error) {
    return {
      result: "unmeasured", reason: error.message, header: data.header,
      parsed: { renders: data.renders.length, witnesses: data.witnesses.length, markers: data.markers.length },
    };
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [path, id, placeSha256, sourceSha256, source, profile, mode] = process.argv.slice(2);
  try {
    assert(["on", "off"].includes(mode),
      "usage: node tests/studio/analyze.mjs LOG ID PLACE_SHA SOURCE_SHA studio|synthetic short|sustained on|off");
    assert(statSync(path).size <= exportLimit, "export exceeds input limit");
    const report = analyze(readFileSync(path, "utf8"), { id, placeSha256, sourceSha256, source, profile, observer: mode === "on" });
    console.log(JSON.stringify(report, null, 2));
    if (report.result === "unmeasured" && report.reason !== "observer-off control") process.exitCode = 1;
  } catch (error) {
    console.log(JSON.stringify({ result: "unmeasured", reason: error.message }));
    process.exitCode = 1;
  }
}
