local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local paths = require("./place-paths")
local invariants = require("./place-invariants")
local inputs = require("./static-visual-inputs")
local visuals = require("./static-visuals")

local mode, rawPath, finalPath, reportPath, manifestPath, catalogPath, revision = table.unpack(process.args)
assert(#process.args == 7 and (mode == "audit" or mode == "apply")
    and #revision <= 128 and revision:match("^[%w._-]+$"),
    "usage: place-audit.luau <audit|apply> <raw.rbxl> <final.rbxl> <report.json> <manifest.tsv> <catalog.tsv> <source-revision>")

local guarded = paths.new(rawPath, finalPath, reportPath)
local manifest = guarded.input(manifestPath, ".tsv")
local catalog = guarded.input(catalogPath, ".tsv")
local report = {
    version = 1,
    mode = mode,
    provenance = {sourceRevision = revision, tool = "place-audit-v1", lune = _VERSION},
    validation = {input = "not_run", eligibility = "not_run", roundTrip = "not_run",
        preservation = "not_run", rawImmutable = "not_run", publication = "not_run"},
}
local records = {}
local finalCandidate, reportCandidate
local phase = "input"

local function stagedReport()
    reportCandidate = paths.temporary(guarded.report)
    fs.writeFile(reportCandidate, serde.encode("json", report, true) .. "\n")
end

local function summarize(success)
    local counts = {candidates = #records, accepted = 0, skipped = 0, rejected = 0}
    local sorted = {}
    for _, record in records do
        if not record.status then
            record.status = if success then "accepted" else "skipped"
            record.reason = if success then "compatible pre-authored visual mesh" else "run failed before publication"
        end
        counts[record.status] += 1
        table.insert(sorted, serde.encode("json", record))
    end
    table.sort(sorted)
    -- String ordinals make this a JSON object even when no candidates exist.
    report.candidates = {}
    for index, encoded in sorted do
        report.candidates[tostring(index)] = serde.decode("json", encoded)
    end
    report.counts = counts
end

local ok, problem = pcall(function()
    assert(_VERSION:match("^Lune 0%.11%.2%+%d+$"), "this stage requires Lune 0.11.2")
    local raw = fs.readFile(guarded.raw)
    report.provenance.rawSha256 = serde.hash("sha256", raw)
    report.provenance.rawBytes = #raw
    assert(raw:sub(1, 8) == "<roblox!", "expected a binary raw .rbxl")
    local place = roblox.deserializePlace(raw)
    invariants.validate(place)
    local original = invariants.digest(place)
    report.before = invariants.inventory(place)
    report.before.normalizedSha256 = original
    report.validation.input = "passed"

    phase = "eligibility"
    local entries, assets, digests = inputs.load(manifest, catalog, guarded)
    report.provenance.manifestSha256 = digests.manifestSha256
    report.provenance.catalogSha256 = digests.catalogSha256
    local plan = visuals.plan(place, entries, assets, records)
    assert(plan, "rejected static visual input")
    report.validation.eligibility = "passed"
    visuals.apply(plan)

    phase = "roundTrip"
    local expected = invariants.digest(place)
    local binary = roblox.serializePlace(place)
    if mode == "apply" then
        finalCandidate = paths.temporary(guarded.final)
        fs.writeFile(finalCandidate, binary)
        binary = fs.readFile(finalCandidate)
    end
    local reopened = roblox.deserializePlace(binary)
    invariants.validate(reopened)
    assert(invariants.digest(reopened) == expected, "reopened place differs from the expected serialized structure")
    report.after = invariants.inventory(reopened)
    report.after.normalizedSha256 = expected
    report.after.bytes = #binary
    report.after.sha256 = serde.hash("sha256", binary)
    report.validation.roundTrip = "passed"

    phase = "preservation"
    visuals.restore(reopened, plan)
    assert(invariants.digest(reopened) == original,
        "reopened place differs from raw outside the authorized mesh substitutions")
    report.validation.preservation = "passed"

    phase = "rawImmutable"
    assert(fs.readFile(guarded.raw) == raw, "raw place changed during audit")
    report.validation.rawImmutable = "passed"

    phase = "publication"
    report.result = if #records == 0 then "no_candidates" else "validated"
    report.validation.publication = if mode == "apply" then "passed" else "audit_only"
    summarize(true)
    stagedReport()
    paths.publish(reportCandidate, guarded.report)
    reportCandidate = nil
    if finalCandidate then
        paths.publish(finalCandidate, guarded.final)
        finalCandidate = nil
    end
end)

if reportCandidate then
    fs.removeFile(reportCandidate)
    reportCandidate = nil
end
if finalCandidate then
    fs.removeFile(finalCandidate)
end
if not ok then
    report.validation[phase] = "failed"
    report.result = "rejected"
    report.error = (tostring(problem):gsub("^.-:%d+: ", ""))
    -- Reset statuses assigned before an I/O failure.
    for _, record in records do
        if record.status == "accepted" then
            record.status = nil
        end
    end
    summarize(false)
    stagedReport()
    paths.publish(reportCandidate, guarded.report)
    warn(report.error)
    process.exit(1)
end

print(report.result .. " (" .. report.counts.candidates .. " candidates, " .. mode .. ")")
