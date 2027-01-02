import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const [place, side, ...extra] = process.argv.slice(2);
assert(place && ["client", "server"].includes(side) && extra.length === 0,
  "usage: node tests/studio/resource/bundle.mjs PLACE client|server");

const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const sha = (data) => createHash("sha256").update(data).digest("hex");
const placeSha256 = sha(readFileSync(place));
const capture = read("capture.luau");
const session = read("session.luau");
const route = read("../route.luau");
const baseline = read("../baseline.client.luau");
const sourceSha256 = sha([read("bundle.mjs"), capture, session, route, baseline].join("\0"));

// Keep the released timing tools untouched. Use their actual driver and route, with
// the timing observer/startup wrapper replaced by the resource capture's lifecycle.
const driver = baseline.match(/^local function run\(\)\n[\s\S]+?(?=\n\nstart\.Event:Connect)/m)?.[0];
const driverTail = driver?.match(/^    capture\.run\(function\(\)\n[\s\S]+?(        Route\.run\(capture, config\.profile, \{\n[\s\S]+?\n        \}\))\n    end\)\nend$/m);
assert(driverTail, "baseline route driver assembly boundary changed");
const hashPreflight = /^    assert\(hash\("abc"\) == "[a-f0-9]{64}",\n +".+"\)\n/m;
const setup = driver.slice(0, driverTail.index);
assert(hashPreflight.test(setup), "baseline checksum preflight boundary changed");
const resourceDriver = setup.replace(hashPreflight, "")
  + driverTail[1].replace("config.profile", '"short"').replace(/^    /gm, "") + "\nend";

const settings = `local config = {
    side = "${side}",
    variant = "one-field-short-resource",
    placeSha256 = "${placeSha256}",
    sourceSha256 = "${sourceSha256}",
}`;
const routeModule = `local Route = (function()\n${route}\nend)()\n`;
const captureModule = `local Capture = (function()\n${capture}\nend)()\n`;
const insertion = "-- CLIENT_ROUTE_DRIVER";
assert(session.split(insertion).length === 2, "resource driver insertion point changed");
process.stdout.write([settings, side === "client" ? routeModule : "", captureModule,
  session.replace(insertion, side === "client" ? resourceDriver : "local run = nil")].join("\n"));
process.stderr.write(`placeSha256=${placeSha256}\nsourceSha256=${sourceSha256}\n`);
