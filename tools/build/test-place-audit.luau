local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local inputs = require("./static-visual-inputs")
local invariants = require("./place-invariants")
local paths = require("./place-paths")

local raw, dir, revision = table.unpack(process.args)
assert(#process.args == 3, "usage: test-place-audit.luau <raw.rbxl> <new-evidence-directory> <source-revision>")
local source = fs.readFile(raw)
local rawPlace = roblox.deserializePlace(source)
assert(rawPlace.Workspace.Field, "expected the built one-field place")
assert(rawPlace.ServerScriptService.TS.main:IsA("Script"), "expected built server entry point")
fs.writeDir(dir)

local final = dir .. "/final.rbxl"
local reportPath = dir .. "/report.json"
local emptyManifest = "tools/build/static-manifest.tsv"
local emptyCatalog = "tools/build/asset-catalog.tsv"

local function run(mode, input, output, report, manifest, catalog)
    local result = process.exec("lune", {
        "run", "tools/build/place-audit.luau", mode, input, output, report, manifest, catalog, revision,
    })
    if fs.isFile(report) then
        return result, serde.decode("json", fs.readFile(report))
    end
    return result, nil
end

local function success(mode, input, output, reportPathname, manifest, catalog, count)
    local result, report = run(mode, input, output, reportPathname, manifest, catalog)
    assert(result.ok, result.stdout .. result.stderr)
    assert(report and report.counts.candidates == count and report.counts.accepted == count,
        "built place must yield an explicit audit report")
    assert(report.counts.rejected == 0 and report.counts.skipped == 0)
    assert(report.validation.roundTrip == "passed" and report.validation.preservation == "passed"
        and report.validation.rawImmutable == "passed")
    return report
end

local rawDigest = invariants.digest(rawPlace)
local audit = success("audit", raw, final, dir .. "/audit.json", emptyManifest, emptyCatalog, 0)
assert(audit.result == "no_candidates" and not fs.metadata(final).exists)
local auditJson = fs.readFile(dir .. "/audit.json")
assert(auditJson:find('"candidates": {}', 1, true))
local _, emptyRefMaps = auditJson:gsub('"uniqueMeshAndTextureRefs": {}', "")
assert(emptyRefMaps == 2, "zero asset inventories must be JSON objects")
local baseline = success("apply", raw, final, reportPath, emptyManifest, emptyCatalog, 0)
assert(baseline.result == "no_candidates" and baseline.before.instances == baseline.after.instances)
local reopened = roblox.deserializePlace(fs.readFile(final))
assert(invariants.digest(reopened) == rawDigest and rawDigest == baseline.after.normalizedSha256)
assert(reopened.Workspace.Field and reopened.ServerScriptService.TS.main:IsA("Script"))
assert(fs.readFile(raw) == source)
print("PASS zero-candidate audit, separate readback and raw preservation")

local baselineFinal = fs.readFile(final)
local safetyFailures = {}
local protectedDirectory = process.exec("mktemp", {"-d", "/tmp/coa4-report-source.XXXXXXXX"})
assert(protectedDirectory.ok, protectedDirectory.stderr)
local protectedPath = protectedDirectory.stdout:gsub("\n$", "")
local protectedSource = protectedPath .. "/Field.model.json"
local protectedBytes = '{"ClassName":"Model"}\n'
fs.writeFile(protectedSource, protectedBytes)
local overwrite = run("audit", raw, final, protectedSource, emptyManifest, emptyCatalog)
local sourcePreserved = fs.readFile(protectedSource) == protectedBytes
fs.removeDir(protectedPath)
if overwrite.ok or not sourcePreserved or not overwrite.stderr:find("output must be under dist", 1, true) then
    table.insert(safetyFailures, "audit accepted a report outside dist or changed its source bytes")
end

for _, path in {{"ServerScriptService"}, {"StarterPlayer", "StarterPlayerScripts"}} do
    local malformed = roblox.deserializePlace(source)
    local original = invariants.resolve(malformed, path)
    local folder = roblox.Instance.new("Folder")
    folder.Name = original.Name
    folder.Parent = original.Parent
    for _, child in original:GetChildren() do
        child.Parent = folder
    end
    original:Destroy()
    local invalidMount = dir .. "/wrong-" .. folder.Name .. ".rbxl"
    fs.writeFile(invalidMount, roblox.serializePlace(malformed))
    local mountResult, mountReport = run("apply", invalidMount, final, dir .. "/wrong-" .. folder.Name .. ".json",
        emptyManifest, emptyCatalog)
    local expected = "wrong class: " .. table.concat(path, "/")
    if mountResult.ok or not mountReport or mountReport.error ~= expected then
        table.insert(safetyFailures, "apply accepted or misdiagnosed a wrong-class " .. table.concat(path, "/"))
    end
end
assert(#safetyFailures == 0, table.concat(safetyFailures, "\n"))
assert(fs.readFile(final) == baselineFinal, "rejected safety checks changed the existing zero-candidate output")
print("PASS protects source report destinations and critical mount container classes")

local mesh = "rbxassetid://10001"
local newMesh = "rbxassetid://10002"
local texture = "rbxassetid://10003"
local fixture = dir .. "/fixture.rbxl"
local manifest = dir .. "/fixture-manifest.tsv"
local catalog = dir .. "/fixture-catalog.tsv"
local model = dir .. "/fixture-model.rbxm"
local manifestContents = "static-visual-manifest-v1\nvisual-one\tchunk-one\t" .. mesh .. "\tasset-one\n"
local catalogContents = "static-visual-catalog-v1\nasset-one\t" .. newMesh .. "\tfixture-model.rbxm\n"
fs.writeFile(manifest, manifestContents)
fs.writeFile(catalog, catalogContents)

local function visual(asset)
    local part = roblox.Instance.new("MeshPart")
    part.Name = "Visual"
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.AudioCanCollide = false
    part.EnableFluidForces = false
    part.Size = roblox.Vector3.new(2, 1, 2)
    part.MeshContent = roblox.Content.fromUri(asset)
    part.TextureContent = roblox.Content.fromUri(texture)
    return part
end

fs.writeFile(model, roblox.serializeModel({visual(newMesh)}))

local folder = roblox.Instance.new("Folder")
folder.Name = "OfflineVisuals"
folder.Parent = rawPlace.Workspace
local part = visual(mesh)
part:AddTag("BatchableStatic")
part:SetAttribute("StaticVisualSourceId", "visual-one")
part:SetAttribute("StaticVisualChunkId", "chunk-one")
part.CFrame = roblox.CFrame.new(8, 2, 8) * roblox.CFrame.Angles(0, math.rad(45), 0)
part.Parent = folder

local proxy = roblox.Instance.new("Part")
proxy.Name = "Proxy"
proxy.Anchored = true
proxy.CanCollide = true
proxy.CanQuery = true
proxy.CanTouch = false
proxy.Transparency = 1
proxy.CFrame = part.CFrame
proxy.Size = part.Size
proxy:AddTag("ProtectedFixtureProxy")
proxy:SetAttribute("ProxyId", "proxy-one")
proxy.Parent = folder
local function fixtureBytes()
    return roblox.serializePlace(rawPlace)
end
local originalFixture = fixtureBytes()
fs.writeFile(fixture, originalFixture)

local acceptedAudit = success("audit", fixture, dir .. "/unused.rbxl", dir .. "/accept-audit.json", manifest, catalog, 1)
assert(not fs.metadata(dir .. "/unused.rbxl").exists)
local accepted = success("apply", fixture, final, reportPath, manifest, catalog, 1)
assert(accepted.after.normalizedSha256 == acceptedAudit.after.normalizedSha256)
assert(accepted.candidates["1"].sourceMesh == mesh and accepted.candidates["1"].replacementMesh == newMesh
    and accepted.candidates["1"].sourceId == "visual-one" and accepted.candidates["1"].chunkId == "chunk-one")
local knownGood, knownReport = fs.readFile(final), fs.readFile(reportPath)
assert(serde.hash("sha256", knownGood) == accepted.after.sha256)
assert(accepted.before.uniqueMeshAndTextureRefs[mesh] == true
    and accepted.after.uniqueMeshAndTextureRefs[mesh] == nil
    and accepted.after.uniqueMeshAndTextureRefs[newMesh] == true)
local roundTrip = roblox.deserializePlace(knownGood)
local outputVisual = roundTrip.Workspace.OfflineVisuals.Visual
local outputProxy = roundTrip.Workspace.OfflineVisuals.Proxy
assert(outputVisual.MeshContent.Uri == newMesh and outputVisual.TextureContent.Uri == texture)
assert(outputVisual.CFrame == part.CFrame and outputVisual.Size == part.Size
    and outputVisual:HasTag("BatchableStatic") and outputVisual:GetAttribute("StaticVisualSourceId") == "visual-one")
assert(not outputVisual.CanCollide and not outputVisual.CanTouch and not outputVisual.CanQuery)
assert(outputProxy.CFrame == proxy.CFrame and outputProxy.Size == proxy.Size and outputProxy.CanCollide
    and outputProxy.CanQuery and not outputProxy.CanTouch and outputProxy:HasTag("ProtectedFixtureProxy")
    and outputProxy:GetAttribute("ProxyId") == "proxy-one")
assert(roundTrip.Workspace.StreamingEnabled == rawPlace.Workspace.StreamingEnabled
    and roundTrip.Workspace.StreamingTargetRadius == rawPlace.Workspace.StreamingTargetRadius)
outputVisual.MeshContent = roblox.Content.fromUri(mesh)
assert(invariants.digest(roundTrip) == invariants.digest(roblox.deserializePlace(originalFixture)))

success("apply", fixture, final, reportPath, manifest, catalog, 1)
assert(fs.readFile(final) == knownGood and fs.readFile(reportPath) == knownReport, "repeat changed output/report")
assert(fs.readFile(fixture) == originalFixture and fs.readFile(raw) == source)
print("PASS approved visual substitution, preserved proxy/streaming, deterministic rerun")

local sharedManifest = dir .. "/shared-manifest.tsv"
local sharedCatalog = dir .. "/shared-catalog.tsv"
local sharedFixture = dir .. "/shared.rbxl"
local sharedFinal = dir .. "/shared-final.rbxl"
local sharedReport = dir .. "/shared-report.json"
local alias = part:Clone()
alias.Name = "SecondVisual"
alias:SetAttribute("StaticVisualSourceId", "visual-two")
alias:SetAttribute("StaticVisualChunkId", "chunk-two")
alias.CFrame += roblox.Vector3.new(4, 0, 4)
alias.Parent = folder
fs.writeFile(sharedFixture, fixtureBytes())
alias:Destroy()
fs.writeFile(sharedManifest, manifestContents .. "visual-two\tchunk-two\t" .. mesh .. "\tasset-two\n")
fs.writeFile(sharedCatalog, catalogContents .. "asset-two\t" .. newMesh .. "\tfixture-model.rbxm\n")
local guards = paths.new(sharedFixture, sharedFinal, sharedReport)
local _, assets = inputs.load(sharedManifest, guards.input(sharedCatalog, ".tsv"), guards)
assert(assets["asset-one"].model == assets["asset-two"].model, "catalog aliases decoded the same model twice")
local shared = success("apply", sharedFixture, sharedFinal, sharedReport, sharedManifest, sharedCatalog, 2)
assert(shared.candidates["1"].replacementModelSha256 == shared.candidates["2"].replacementModelSha256)
print("PASS shared catalog model resolves once across two substitutions")

local isolated = dir .. "/isolated-eligibility"
fs.writeDir(isolated)
for _, module in {"static-visuals", "place-invariants", "static-visual-contract"} do
    local implementation = "tools/build/" .. module .. ".luau"
    fs.writeFile(isolated .. "/" .. module .. ".luau", fs.readFile(implementation))
end
fs.writeFile(isolated .. "/static-visual-inputs.luau", 'error("eligibility loaded the file adapter")\n')
fs.writeFile(isolated .. "/verify.luau", [=[
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local visuals = require("./static-visuals")
local raw, model, sourceMesh, replacementMesh = table.unpack(process.args)
local place = roblox.deserializePlace(fs.readFile(raw))
local modelParts = roblox.deserializeModel(fs.readFile(model))
local entries = {["visual-one"] = {chunkId = "chunk-one", mesh = sourceMesh, replacementId = "asset-one"}}
local assets = {["asset-one"] = {
    mesh = replacementMesh,
    filename = "fixture-model.rbxm",
    model = {root = modelParts[1], sha256 = require("@lune/serde").hash("sha256", fs.readFile(model))},
}}
local records = {}
local plan = visuals.plan(place, entries, assets, records)
assert(plan and #plan == 1 and #records == 1, "expected one eligible normalized entry")
visuals.apply(plan)
assert(place.Workspace.OfflineVisuals.Visual.MeshContent.Uri == replacementMesh)
]=])
local independent = process.exec("lune", {"run", isolated .. "/verify.luau", fixture, model, mesh, newMesh})
assert(independent.ok, independent.stdout .. independent.stderr)
print("PASS normalized eligibility runs with the file adapter unavailable")

local function rejected(label, expected, input, manifestPath, catalogPath)
    local result, report = run("apply", input or fixture, final, dir .. "/" .. label .. ".json",
        manifestPath or manifest, catalogPath or catalog)
    assert(result.code == 1 and report and report.result == "rejected", result.stdout .. result.stderr)
    local details = serde.encode("json", report)
    assert(details:find(expected, 1, true), label .. " rejected for unexpected reason: " .. details)
    assert(fs.readFile(final) == knownGood, "failed run changed the known-good final")
    print("PASS rejects " .. label .. " and retains final")
end

for _, module in {"RuntimeLib", "Promise"} do
    local malformed = roblox.deserializePlace(originalFixture)
    malformed.ReplicatedStorage.rbxts_include[module]:Destroy()
    local missingModule = dir .. "/missing-" .. module .. ".rbxl"
    fs.writeFile(missingModule, roblox.serializePlace(malformed))
    rejected("missing-" .. module, "missing path: ReplicatedStorage/rbxts_include/" .. module, missingModule)
end

local function rejectMalformed(label, place, expected)
    local badField = dir .. "/" .. label .. ".rbxl"
    fs.writeFile(badField, roblox.serializePlace(place))
    rejected(label, expected, badField)
end
for _, name in {"Grass", "Spawn", "NorthWall", "SouthWall", "EastWall", "WestWall"} do
    local malformed = roblox.deserializePlace(originalFixture)
    malformed.Workspace.Field[name]:Destroy()
    rejectMalformed("missing-" .. name, malformed, "missing path: Workspace/Field/" .. name)
end
for _, case in {
    {"Grass", "Anchored", false},
    {"NorthWall", "CanCollide", false},
    {"Spawn", "CanQuery", true},
} do
    local name, property, value = table.unpack(case)
    local malformed = roblox.deserializePlace(originalFixture)
    malformed.Workspace.Field[name][property] = value
    rejectMalformed(name .. "-" .. property, malformed, "invalid physics: Workspace/Field/" .. name)
end

for index, path in {
    "ServerScriptService/TS/services",
    "ServerScriptService/TS/infrastructure",
    "ServerScriptService/TS/infrastructure/farm-session",
    "ServerScriptService/TS/services/farming/farm-service",
    "StarterPlayer/StarterPlayerScripts/TS/controllers",
    "StarterPlayer/StarterPlayerScripts/TS/components",
    "ReplicatedStorage/TS/definitions/layout",
} do
    local malformed = roblox.deserializePlace(originalFixture)
    invariants.resolve(malformed, path:split("/")):Destroy()
    rejectMalformed("missing-startup-" .. index, malformed, "missing path: " .. path)
end
for index, path in {"ReplicatedFirst/TS/join", "ServerScriptService/TS/main", "StarterPlayer/StarterPlayerScripts/TS/main"} do
    local malformed = roblox.deserializePlace(originalFixture)
    invariants.resolve(malformed, path:split("/")).Disabled = true
    rejectMalformed("disabled-entry-" .. index, malformed, "disabled entry script: " .. path)
end
local wrongContext = roblox.deserializePlace(originalFixture)
wrongContext.ServerScriptService.TS.main.RunContext = roblox.Enum.RunContext.Client
rejectMalformed("wrong-server-context", wrongContext, "incompatible run context: ServerScriptService/TS/main")

for index, path in {
    "ReplicatedStorage/TS/config",
    "ServerScriptService/TS/network/farm-projection",
    "ServerScriptService/TS/world/farm",
    "StarterPlayer/StarterPlayerScripts/TS/controllers/camera/isometric-camera",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/shadow",
    "StarterPlayer/StarterPlayerScripts/TS/state/fields",
    "StarterPlayer/StarterPlayerScripts/TS/components/field-component",
    "StarterPlayer/StarterPlayerScripts/TS/components/delivery-component",
    "StarterPlayer/StarterPlayerScripts/TS/controllers/camera/visibility-controller",
    "StarterPlayer/StarterPlayerScripts/TS/controllers/farming/inventory-controller",
    "ReplicatedStorage/TS/contracts/field",
    "ReplicatedStorage/TS/contracts/harvest",
    "ReplicatedStorage/TS/definitions/farm",
    "ReplicatedStorage/TS/geometry/geometry",
    "ReplicatedStorage/TS/math/grid",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/prelude",
    "ServerScriptService/TS/services/farming/field-registry",
    "StarterPlayer/StarterPlayerScripts/TS/network/field",
    "StarterPlayer/StarterPlayerScripts/TS/network/stock",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/crops/catalog",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/crops/field-renderer",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/falling-plants",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/sounds",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/swing",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/inventory/stacks",
    "StarterPlayer/StarterPlayerScripts/TS/state/stock-mirror",
    "StarterPlayer/StarterPlayerScripts/TS/ui/delivery",
    "ReplicatedStorage/TS/definitions/items",
    "ReplicatedStorage/TS/definitions/tools",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/reflect",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/modding",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/flamework",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/metadata",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/utility",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/baseComponent",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/components",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/componentTracker",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/utility",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/services",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/signal",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/maid/Maid",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/t/lib/ts",
    "ServerScriptService/TS/services/farming/harvest-session",
    "ServerScriptService/TS/domain/farming/crop-field",
    "ServerScriptService/TS/domain/farming/farmer",
    "ServerScriptService/TS/domain/inventory/item-stock",
    "ServerScriptService/TS/domain/tools/farm-tool",
    "StarterPlayer/StarterPlayerScripts/TS/network/attributes",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/crops/wheat",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/tools",
    "StarterPlayer/StarterPlayerScripts/TS/ui/quantity",
    "StarterPlayer/StarterPlayerScripts/TS/ui/rounded",
} do
    local malformed = roblox.deserializePlace(originalFixture)
    invariants.resolve(malformed, path:split("/")):Destroy()
    rejectMalformed("missing-import-" .. index, malformed, "missing path: " .. path)
end

local nestedTypeModule = "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/node_modules/@rbxts/t/lib/ts"
local missingNestedType = roblox.deserializePlace(originalFixture)
assert(invariants.resolve(missingNestedType, {"ReplicatedStorage", "rbxts_include", "node_modules", "@rbxts", "t", "lib", "ts"}))
invariants.resolve(missingNestedType, nestedTypeModule:split("/")):Destroy()
rejectMalformed("missing-nested-flamework-t", missingNestedType, "missing path: " .. nestedTypeModule)

local invalid = dir .. "/invalid.rbxl"
local function changed()
    fs.writeFile(invalid, fixtureBytes())
    return invalid
end

rejected("unknown-source", "unknown opted-in source", fixture, emptyManifest)
rejected("unknown-asset", "unknown replacement catalog ID", fixture, manifest, emptyCatalog)
local failedRerun, appliedReport = run("apply", fixture, final, reportPath, manifest, emptyCatalog)
assert(failedRerun.code == 1 and appliedReport.result == "rejected")
assert(fs.readFile(final) == knownGood, "failed rerun replaced the known-good final")
success("apply", fixture, final, reportPath, manifest, catalog, 1)
assert(fs.readFile(reportPath) == knownReport)
print("PASS failed same-path rerun leaves an older final beside a rejected report")
fs.writeFile(invalid, knownGood)
rejected("already-transformed", "input already uses the replacement asset", invalid)
part.CanQuery = true
rejected("queryable-visual", "must be anchored and non-interacting", changed())
part.CanQuery = false
part:SetAttribute("GameplayId", "protected")
rejected("unknown-metadata", "unsupported source attribute", changed())
part:SetAttribute("GameplayId", nil)
local attachment = roblox.Instance.new("Attachment")
attachment.Parent = part
rejected("attached-instance", "expected a childless MeshPart", changed())
attachment:Destroy()
local reference = roblox.Instance.new("ObjectValue")
reference.Name = "ProtectVisual"
reference.Value = part
reference.Parent = folder
rejected("attached-reference", "serialized reference from Workspace.OfflineVisuals.ProtectVisual.Value", changed())
reference:Destroy()
local unsupported = roblox.Instance.new("Part")
unsupported.Name = "Unsupported"
unsupported:AddTag("BatchableStatic")
unsupported:SetAttribute("StaticVisualSourceId", "visual-one")
unsupported:SetAttribute("StaticVisualChunkId", "chunk-one")
unsupported.Parent = folder
rejected("ambiguous-id", "ambiguous source ID", changed())
part.Parent = nil
rejected("unsupported-class", "expected a childless MeshPart", changed())
unsupported:Destroy()
part.Parent = folder
part:RemoveTag("BatchableStatic")
rejected("orphan-metadata", "static visual attributes without BatchableStatic", changed())
part:AddTag("BatchableStatic")
part:SetAttribute("StaticVisualSourceId", 123)
rejected("malformed-id", "missing or malformed source/chunk ID", changed())
part:SetAttribute("StaticVisualSourceId", "visual-one")
local incompatible = visual(newMesh)
incompatible.Size = roblox.Vector3.new(2, 2, 2)
local validModel = fs.readFile(model)
fs.writeFile(model, roblox.serializeModel({incompatible}))
rejected("incompatible-model", "incompatible replacement property: Size")
fs.writeFile(model, validModel)
fs.writeFile(manifest, manifestContents .. "visual-one\tchunk-two\t" .. mesh .. "\tasset-one\n")
rejected("duplicate-manifest", "duplicate manifest source ID")
fs.writeFile(manifest, manifestContents)
rawPlace.ServerScriptService.TS.main:Destroy()
rejected("missing-critical-script", "missing path: ServerScriptService/TS/main", changed())

local function rejectAlias(label, destination, expected)
    local aliasReport = dir .. "/" .. label .. ".json"
    local result = run("apply", fixture, destination, aliasReport, manifest, catalog)
    assert(not result.ok and result.stderr:find(expected, 1, true), result.stdout .. result.stderr)
    assert(not fs.metadata(aliasReport).exists and fs.readFile(fixture) == originalFixture
        and fs.readFile(final) == knownGood)
    print("PASS refuses " .. label)
end

rejectAlias("canonical-alias", dir .. "/./fixture.rbxl", "file alias")
local link = dir .. "/link.rbxl"
assert(process.exec("ln", {"-s", "fixture.rbxl", link}).ok)
rejectAlias("symlink-alias", link, "output is a symlink")
fs.removeFile(link)
assert(process.exec("ln", {fixture, link}).ok)
rejectAlias("hardlink-alias", link, "file alias")
fs.removeFile(link)
assert(fs.readFile(raw) == source)
print("PASS focused offline place audit contract")
