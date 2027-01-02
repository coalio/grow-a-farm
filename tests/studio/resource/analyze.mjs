import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { closeSync, openSync, readSync } from "node:fs";
import { pathToFileURL } from "node:url";

const runPattern = /^[a-f\d]{8}-(?:[a-f\d]{4}-){3}[a-f\d]{12}$/i;
const digestPattern = /^[a-f0-9]{64}$/;
const exportLimit = 256 * 1024;
const variant = "one-field-short-resource";
const phases = [
  "approach", "harvest", "harvest_settle", "exit", "off_pad", "deposit",
  "deposit_settle", "hold", "return", "regrowth", "lap_end",
];
const metrics = [
  { name: "memoryMB", unit: "MB", scope: "engine-reported session memory" },
  { name: "instances", unit: "count", scope: "instances in memory on this side", count: true },
  { name: "dataSendKBps", unit: "kB/s", scope: "approximate aggregate send rate from this side" },
  { name: "dataReceiveKBps", unit: "kB/s", scope: "approximate aggregate receive rate on this side" },
  { name: "pingSeconds", unit: "s", scope: "engine-reported isolated round-trip latency of the sole player" },
  { name: "sceneDraws", unit: "count", scope: "client scene draw calls", side: "client", count: true },
  { name: "sceneTriangles", unit: "count", scope: "client scene rendered triangles", side: "client", count: true },
  { name: "heartbeatSeconds", unit: "s", scope: "server task scheduler update time", side: "server" },
  { name: "physicsStepSeconds", unit: "s", scope: "server physics update time", side: "server" },
  { name: "movingPrimitives", unit: "count", scope: "server moving simulated components", side: "server", count: true },
];

const nonnegative = (value) => Number.isFinite(value) && value >= 0;
const guid = (value) => typeof value === "string" && runPattern.test(value);
const shortText = (value) => typeof value === "string" && /^[ -~]{1,72}$/.test(value);

function readBounded(path) {
  const fd = openSync(path, "r");
  const bytes = Buffer.alloc(exportLimit + 1);
  try {
    let offset = 0;
    while (offset < bytes.length) {
      const count = readSync(fd, bytes, offset, bytes.length - offset, null);
      if (count === 0) break;
      offset += count;
    }
    assert(offset <= exportLimit, "log exceeds input budget");
    return new TextDecoder("utf-8", { fatal: true }).decode(bytes.subarray(0, offset));
  } finally {
    closeSync(fd);
  }
}

function parse(path, side, pins) {
  const rows = [];
  const marks = [];
  const duration = side === "client" ? 100 : 140;
  const phaseLimit = side === "client" ? 64 : 0;
  let head, end, receiptSeen = false;
  let sequence = 0;
  for (const line of readBounded(path).split(/\r?\n/)) {
    const token = /FARMSTATS\d+\b|Resource export finished /.exec(line);
    if (!token) continue;
    assert(Buffer.byteLength(line.slice(0, token.index)) <= 124, "log prefix exceeds budget");
    const message = line.slice(token.index);
    if (token[0] === "Resource export finished ") {
      assert(end && !receiptSeen &&
        message === `Resource export finished ${pins.id} ${side} (${sequence} records)`,
      "export receipt mismatch or mixed attempts");
      receiptSeen = true;
      continue;
    }
    assert(Buffer.byteLength(message) <= 896, "record exceeds message budget");
    const match = /^FARMSTATS1 (\S+) (client|server) ([1-9]\d*) ([a-f0-9]{64}) (HEAD|PHASE|ROW|END) (.+)$/.exec(message);
    assert(match, "malformed or truncated record");
    const [, id, actualSide, index, checksum, kind, payload] = match;
    assert(id === pins.id && actualSide === side, "run or side mismatch");
    sequence++;
    assert(!end && index === String(sequence) && sequence <= duration + phaseLimit + 2,
      "invalid sequence, repeated attempt or record limit");
    const hash = createHash("sha256").update(`${id} ${side} ${index} ${kind} ${payload}`).digest("hex");
    assert.equal(hash, checksum, "record checksum mismatch");
    const data = JSON.parse(payload);
    assert(data && typeof data === "object", "invalid record body");

    if (sequence === 1) {
      assert(kind === "HEAD" && !Array.isArray(data), "missing HEAD");
      assert(data.id === id && data.side === side && data.variant === variant &&
        data.placeSha256 === pins.place && data.sourceSha256 === pins.companion &&
        data.environment === "studio-play" && shortText(data.engine), "resource provenance mismatch");
      assert(data.receipt === undefined || (guid(data.receipt) && data.receipt !== id), "invalid receipt ID");
      head = data;
    } else if (kind === "PHASE") {
      assert(rows.length === 0 && marks.length < phaseLimit && Array.isArray(data) && data.length === 3,
        "phase capacity or order mismatch");
      const [lap, phase, time] = data;
      assert(lap === 1 + Math.floor(marks.length / phases.length) && phase === phases[marks.length % phases.length],
        "invalid route phase order");
      assert(nonnegative(time) && time <= duration && time >= (marks.at(-1)?.[2] ?? 0), "invalid phase clock");
      marks.push(data);
    } else if (kind === "ROW") {
      assert(rows.length < duration && Array.isArray(data) && data.length === 2 + metrics.length, "invalid row shape");
      const [from, to] = data;
      assert(nonnegative(from) && nonnegative(to) && from <= to && to < duration &&
        (!rows.length || (from > rows.at(-1)[0] && from >= rows.at(-1)[1])), "invalid sample clock");
      for (const [i, metric] of metrics.entries()) {
        const value = data[i + 2];
        if (metric.side && metric.side !== side) {
          assert(value === "wrong-side", `invalid wrong-side metric ${metric.name}`);
        } else {
          assert(value === "read-error" || value === "unavailable" ||
            (nonnegative(value) && (!metric.count || Number.isSafeInteger(value))), `invalid metric ${metric.name}`);
        }
      }
      rows.push(data);
    } else {
      assert(kind === "END" && !Array.isArray(data), "unexpected record kind");
      assert(data.count === rows.length && data.phases === marks.length, "END counts mismatch");
      assert(["complete", "cancelled", "timeout", "fault", "overflow"].includes(data.status) &&
        data.receipt === head.receipt, "invalid terminal status or receipt");
      assert(nonnegative(data.stopped) && data.stopped >= Math.max(rows.at(-1)?.[1] ?? 0, marks.at(-1)?.[2] ?? 0),
        "invalid stop clock");
      end = data;
    }
  }
  assert(end, "missing end record");
  assert(receiptSeen, "missing export receipt");

  if (end.status === "complete") {
    assert(end.stopped < duration && rows.length > 0 && head.receipt, "incomplete terminal evidence");
    if (side === "client") {
      assert(shortText(head.viewport) && shortText(head.graphicsSetting), "missing client route settings");
      assert(marks.length % phases.length === 0 && marks.length > 0 &&
        marks.at(-1)[2] - marks[0][2] >= 45 - 1e-6, "missing complete short route");
    }
  }
  return { head, end, rows, marks };
}

function summarize(trace) {
  const { head, end, rows, marks } = trace;
  const gaps = [];
  for (const [i, row] of rows.entries()) {
    if (i > 0 && row[0] - rows[i - 1][1] > 1.5) gaps.push({ from: rows[i - 1][1], to: row[0] });
  }
  const intervals = [];
  let assigned = 0;
  for (let i = 1; i < marks.length; i++) {
    const [lap, name, from] = marks[i - 1];
    const [nextLap, , to] = marks[i];
    if (lap !== nextLap) continue;
    // A read that touches a boundary can contain values from either phase.
    const samples = rows.reduce((count, row) => count + Number(row[0] > from && row[1] < to), 0);
    assigned += samples;
    intervals.push({ lap, name, from, to, samples });
  }
  const summary = {};
  for (const [i, metric] of metrics.entries()) {
    let sampledHighWater = null;
    let highWaterRow = null;
    let observed = 0;
    const missing = {};
    for (const [index, row] of rows.entries()) {
      const value = row[i + 2];
      if (typeof value === "string") missing[value] = (missing[value] ?? 0) + 1;
      else {
        if (sampledHighWater === null || value > sampledHighWater) {
          sampledHighWater = value;
          highWaterRow = index + 1;
        }
        observed++;
      }
    }
    summary[metric.name] = { unit: metric.unit, scope: metric.scope, observed, missing, sampledHighWater, highWaterRow };
  }
  return {
    status: end.status, engine: head.engine, viewport: head.viewport, graphicsSetting: head.graphicsSetting,
    count: rows.length, stoppedSeconds: end.stopped,
    firstSampleSeconds: rows[0]?.[0] ?? null,
    lastSampleSeconds: rows.at(-1)?.[1] ?? null,
    tailSeconds: rows.length ? end.stopped - rows.at(-1)[1] : null,
    whollyUnobservedSeconds: rows.length ? null : end.stopped,
    gaps, phases: intervals, unassignedRows: rows.length - assigned, metrics: summary,
  };
}

export function runCli(args, write = console.log) {
  const [clientPath, serverPath, id, place, companion, ...extra] = args;
  const failures = [];
  const traces = {};
  const pins = { id, place, companion };
  if (!clientPath || !serverPath || extra.length || !guid(id) ||
    !digestPattern.test(place ?? "") || !digestPattern.test(companion ?? "")) {
    failures.push("usage: node tests/studio/resource/analyze.mjs CLIENT_LOG SERVER_LOG RUN_ID PLACE_SHA COMPANION_SHA");
  } else {
    for (const [side, path] of [["client", clientPath], ["server", serverPath]]) {
      try {
        traces[side] = parse(path, side, pins);
        const status = traces[side].end.status;
        if (status !== "complete") failures.push(`${side} capture status ${status}`);
      } catch (error) {
        failures.push(`${side}: ${error.code && error.code !== "ERR_ASSERTION" ? error.code : error.message}`);
      }
    }
  }

  const { client, server } = traces;
  if (!failures.length && (client.end.receipt !== server.end.receipt || client.head.engine !== server.head.engine ||
      server.end.stopped < client.end.stopped)) {
    failures.push("cross-side completion receipt, engine or capture envelope mismatch");
  }
  const paired = failures.length === 0;
  const result = {
    result: paired ? "diagnostic" : "unmeasured",
    reason: failures.length ? failures.join("; ") : undefined,
    runId: id, placeSha256: place, sourceSha256: companion, variant,
    alignment: {
      trial: paired ? "paired by run gate and operator-transferred terminal receipt" : "unverified",
      clock: "separate local monotonic seconds from capture start",
      earlyJoin: "unobserved",
      clientPhases: "local read brackets strictly within successive phase anchors",
      serverPhases: "unavailable",
      serverPhaseReason: "gate and terminal receipt establish causal enclosure without a measured clock offset or error bound",
    },
    client: client ? summarize(client) : undefined,
    server: server ? summarize(server) : undefined,
  };
  write(JSON.stringify(result, null, 2));
  return paired ? 0 : 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  process.exitCode = runCli(process.argv.slice(2));
}
