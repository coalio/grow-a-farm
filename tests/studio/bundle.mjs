import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";

const [place, profile, observerMode] = process.argv.slice(2);
assert(place && ["short", "sustained"].includes(profile) && ["on", "off"].includes(observerMode),
  "usage: node tests/studio/bundle.mjs PLACE short|sustained on|off");
assert(observerMode === "on" || profile === "short", "observer-off mode is a short control");

const files = ["sample.luau", "route.luau", "export.luau", "baseline.client.luau"];
const parts = files.map((file) => readFileSync(new URL(file, import.meta.url), "utf8"));
const sha256 = (bytes) => createHash("sha256").update(bytes).digest("hex");
const placeSha256 = sha256(readFileSync(place));
const sourceSha256 = sha256(parts.join("\0"));
const settings = `local config = {
    profile = "${profile}",
    observer = ${observerMode === "on"},
    placeSha256 = "${placeSha256}",
    sourceSha256 = "${sourceSha256}",
}
`;
const modules = ["Sample", "Route", "Export"].map((name, index) =>
  `local ${name} = (function()\n${parts[index]}\nend)()\n`);
process.stdout.write([settings, ...modules, parts.at(-1)].join("\n"));
process.stderr.write(`placeSha256=${placeSha256}\nsourceSha256=${sourceSha256}\n`);
