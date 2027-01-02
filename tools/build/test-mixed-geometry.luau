local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local invariants = require("./place-invariants")

local built, dir, revision = table.unpack(process.args)
assert(#process.args == 3 and dir:match("^dist/[%w][%w_.-]*$") and not fs.metadata(dir).exists,
    "usage: test-mixed-geometry.luau <built.rbxl> <fresh-directory-under-dist> <source-revision>")
fs.writeDir(dir)

local builtBytes = fs.readFile(built)
local place = roblox.deserializePlace(builtBytes)
local fixture, final, reportPath = dir .. "/mixed.rbxl", dir .. "/final.rbxl", dir .. "/apply.json"
local manifest, catalog, model = dir .. "/manifest.tsv", dir .. "/catalog.tsv", dir .. "/grove.rbxm"
local sceneryPath = {"Workspace", "MixedScenery", "Grove"}
local sourceMesh, bakedMesh, texture = "rbxassetid://51001", "rbxassetid://51002", "rbxassetid://51003"
local scenerySize = roblox.Vector3.new(4, 2, 3)
local sceneryFrame = roblox.CFrame.new(12, 3, 12) * roblox.CFrame.Angles(0, math.rad(45), 0)

local crops = {
    {
        name = "CropA", id = "harvest-a", proxyId = "collider-a",
        frame = roblox.CFrame.new(4, 2, 4) * roblox.CFrame.Angles(0, math.rad(45), 0),
        mesh = sourceMesh, hold = 0.5, distance = 8, query = true, touch = false,
    },
    {
        name = "CropB", id = "harvest-b", proxyId = "collider-b",
        frame = roblox.CFrame.new(8, 3, 8) * roblox.CFrame.Angles(0, math.rad(135), 0),
        mesh = "rbxassetid://51004", hold = 1.25, distance = 12, query = false, touch = true,
    },
}
local cropSize = roblox.Vector3.new(2, 3, 2)
local colliderSize = roblox.Vector3.new(3, 1, 2)
local colliderOffset = roblox.CFrame.new(0, -1, 0)

local function make(class, name, parent)
    local instance = roblox.Instance.new(class)
    instance.Name = name
    instance.Parent = parent
    return instance
end

local function sceneryMesh(uri)
    local part = make("MeshPart", "Grove", nil)
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.AudioCanCollide = false
    part.EnableFluidForces = false
    part.Size = scenerySize
    part.MeshContent = roblox.Content.fromUri(uri)
    part.TextureContent = roblox.Content.fromUri(texture)
    return part
end

local grove = sceneryMesh(sourceMesh)
grove.CFrame = sceneryFrame
grove:AddTag("BatchableStatic")
grove:SetAttribute("StaticVisualSourceId", "grove-source")
grove:SetAttribute("StaticVisualChunkId", "grove-chunk")
grove.Parent = make("Folder", "MixedScenery", place.Workspace)

local plot = make("Model", "MixedPlot", place.Workspace)
local colliders = make("Folder", "Colliders", plot)
for _, spec in crops do
    local crop = make("MeshPart", spec.name, plot)
    crop.MeshContent = roblox.Content.fromUri(spec.mesh)
    crop.TextureContent = roblox.Content.fromUri(texture)
    crop.CFrame = spec.frame
    crop.Size = cropSize
    crop.Anchored = true
    crop.CanCollide = false
    crop.CanQuery = true
    crop.CanTouch = false
    crop:AddTag("ProtectedCrop")
    crop:SetAttribute("HarvestId", spec.id)

    local prompt = make("ProximityPrompt", "Harvest", crop)
    prompt.ActionText = "Harvest " .. spec.id
    prompt.Enabled = true
    prompt.HoldDuration = spec.hold
    prompt.MaxActivationDistance = spec.distance
    prompt.RequiresLineOfSight = false

    local proxy = make("Part", spec.name .. "Collider", colliders)
    proxy.CFrame = spec.frame * colliderOffset
    proxy.Size = colliderSize
    proxy.Anchored = true
    proxy.Transparency = 1
    proxy.CanCollide = true
    proxy.CanQuery = spec.query
    proxy.CanTouch = spec.touch
    proxy:AddTag("ProtectedCollider")
    proxy:SetAttribute("ColliderId", spec.proxyId)

    make("ObjectValue", "HarvestTarget", proxy).Value = crop
    make("ObjectValue", "Collider", crop).Value = proxy
end

local function sha(bytes)
    return serde.hash("sha256", bytes)
end

local raw = roblox.serializePlace(place)
local prebaked = roblox.serializeModel({sceneryMesh(bakedMesh)})
fs.writeFile(fixture, raw)
fs.writeFile(model, prebaked)
fs.writeFile(manifest, "static-visual-manifest-v1\ngrove-source\tgrove-chunk\t" .. sourceMesh .. "\tgrove-baked\n")
fs.writeFile(catalog, "static-visual-catalog-v1\ngrove-baked\t" .. bakedMesh .. "\tgrove.rbxm\n")

local function child(parent, name, class)
    local found
    for _, item in parent:GetChildren() do
        if item.Name == name then
            assert(found == nil, "duplicate fixture node: " .. name)
            found = item
        end
    end
    assert(found and found.ClassName == class, "missing or wrong fixture node: " .. name)
    return found
end

local function assertFrame(actual, authored, name)
    -- Binary place serialization quantizes the authored rotation components.
    assert(actual.Position == authored.Position, "wrong fixture position: " .. name)
    local components = {actual:GetComponents()}
    for index, expected in {authored:GetComponents()} do
        assert(math.abs(components[index] - expected) <= 0.000002, "wrong fixture transform: " .. name)
    end
end

local function assertScene(scene, expectedVisualMesh)
    local scenery = child(scene.Workspace, "MixedScenery", "Folder")
    local visual = child(scenery, "Grove", "MeshPart")
    assert(#scenery:GetChildren() == 1 and #visual:GetChildren() == 0)
    assert(visual.MeshContent.Uri == expectedVisualMesh, "wrong mesh at opted-in scenery path")
    assertFrame(visual.CFrame, sceneryFrame, "Grove")
    assert(visual.TextureContent.Uri == texture and visual.Size == scenerySize)
    assert(visual.Anchored and not visual.CanCollide and not visual.CanQuery and not visual.CanTouch)
    assert(visual:HasTag("BatchableStatic") and visual:GetAttribute("StaticVisualSourceId") == "grove-source"
        and visual:GetAttribute("StaticVisualChunkId") == "grove-chunk")

    local outputPlot = child(scene.Workspace, "MixedPlot", "Model")
    local outputColliders = child(outputPlot, "Colliders", "Folder")
    assert(#outputPlot:GetChildren() == 3 and #outputColliders:GetChildren() == 2)
    for _, spec in crops do
        local crop = child(outputPlot, spec.name, "MeshPart")
        local proxy = child(outputColliders, spec.name .. "Collider", "Part")
        local prompt = child(crop, "Harvest", "ProximityPrompt")
        assert(#crop:GetChildren() == 2 and #proxy:GetChildren() == 1)
        assert(crop.MeshContent.Uri == spec.mesh, "protected mesh changed: " .. spec.id)
        assertFrame(crop.CFrame, spec.frame, spec.id)
        assert(crop.TextureContent.Uri == texture and crop.Size == cropSize)
        assert(crop.Anchored and not crop.CanCollide and crop.CanQuery and not crop.CanTouch)
        assert(crop:HasTag("ProtectedCrop") and crop:GetAttribute("HarvestId") == spec.id)
        assert(prompt.ActionText == "Harvest " .. spec.id and prompt.Enabled and prompt.HoldDuration == spec.hold
            and prompt.MaxActivationDistance == spec.distance and not prompt.RequiresLineOfSight)
        assertFrame(proxy.CFrame, spec.frame * colliderOffset, spec.proxyId)
        assert(proxy.Size == colliderSize)
        assert(proxy.Anchored and proxy.Transparency == 1 and proxy.CanCollide
            and proxy.CanQuery == spec.query and proxy.CanTouch == spec.touch)
        assert(proxy:HasTag("ProtectedCollider") and proxy:GetAttribute("ColliderId") == spec.proxyId)
        assert(child(proxy, "HarvestTarget", "ObjectValue").Value == crop, "wrong harvest target: " .. spec.proxyId)
        assert(child(crop, "Collider", "ObjectValue").Value == proxy, "wrong collider reference: " .. spec.id)
    end
    return visual
end

local rawScene = roblox.deserializePlace(raw)
assertScene(rawScene, sourceMesh)
local rawDigest = invariants.digest(rawScene)

local function run(mode, input, report)
    local result = process.exec("lune", {
        "run", "tools/build/place-audit.luau", mode, input, final, report, manifest, catalog, revision,
    })
    assert(fs.isFile(report), result.stdout .. result.stderr)
    return result, serde.decode("json", fs.readFile(report))
end

local function assertMapping(report)
    assert(report.counts.candidates == 1 and report.counts.accepted == 1
        and report.counts.skipped == 0 and report.counts.rejected == 0)
    local ordinal, mapping = next(report.candidates)
    assert(ordinal == "1" and next(report.candidates, ordinal) == nil and mapping.status == "accepted")
    assert(#mapping.path == #sceneryPath and table.concat(mapping.path, "/") == table.concat(sceneryPath, "/"),
        "wrong substitution report path")
    assert(mapping.class == "MeshPart" and mapping.sourceId == "grove-source" and mapping.chunkId == "grove-chunk"
        and mapping.sourceMesh == sourceMesh and mapping.replacementMesh == bakedMesh and mapping.texture == texture
        and mapping.replacementId == "grove-baked" and mapping.replacementModel == "grove.rbxm"
        and mapping.replacementModelSha256 == sha(prebaked), "wrong substitution report mapping")
end

local function success(mode, path)
    local result, report = run(mode, fixture, path)
    assert(result.code == 0 and report.result == "validated" and report.mode == mode, result.stdout .. result.stderr)
    local v = report.validation
    assert(v.input == "passed" and v.eligibility == "passed" and v.roundTrip == "passed"
        and v.preservation == "passed" and v.rawImmutable == "passed")
    assert(v.publication == (if mode == "apply" then "passed" else "audit_only"))
    assert(report.provenance.rawSha256 == sha(raw) and report.provenance.rawBytes == #raw)
    assert(report.before.normalizedSha256 == rawDigest and report.after.instances == report.before.instances)
    assert(report.before.uniqueMeshAndTextureRefs[sourceMesh] == true and report.after.uniqueMeshAndTextureRefs[sourceMesh] == true
        and report.before.uniqueMeshAndTextureRefs[bakedMesh] == nil and report.after.uniqueMeshAndTextureRefs[bakedMesh] == true)
    assertMapping(report)
    return report
end

local function assertPublished(report)
    local bytes = fs.readFile(final)
    assert(report.after.sha256 == sha(bytes) and report.after.bytes == #bytes, "report does not describe published bytes")
    local scene = roblox.deserializePlace(bytes)
    local visual = assertScene(scene, bakedMesh)
    assert(report.after.normalizedSha256 == invariants.digest(scene), "report normalized digest differs from reopened place")
    visual.MeshContent = roblox.Content.fromUri(sourceMesh)
    assert(invariants.digest(scene) == rawDigest, "reverting the single scenery edit must recover the raw scene")
    return bytes
end

local audit = success("audit", dir .. "/audit.json")
assert(not fs.metadata(final).exists, "audit published a place")
local applied = success("apply", reportPath)
local knownGood = assertPublished(applied)
print("PASS one exact scenery mapping; two protected crops, prompts and colliders survive serialized apply")

local function expectAssertion(message, check, ...)
    local ok, detail = pcall(check, ...)
    assert(not ok and tostring(detail):find(message, 1, true), "negative control missed: " .. message)
end

local wrongMapping = serde.decode("json", fs.readFile(reportPath))
wrongMapping.candidates["1"].path = {"Workspace", "MixedPlot", "CropA"}
expectAssertion("wrong substitution report path", assertMapping, wrongMapping)
local wrongScene = roblox.deserializePlace(knownGood)
wrongScene.Workspace.MixedPlot.CropA.MeshContent = roblox.Content.fromUri(bakedMesh)
expectAssertion("protected mesh changed: harvest-a", assertScene, wrongScene, bakedMesh)
wrongScene.Workspace.MixedPlot.CropA.MeshContent = roblox.Content.fromUri(sourceMesh)
wrongScene.Workspace.MixedPlot.Colliders.CropACollider.HarvestTarget.Value = wrongScene.Workspace.MixedPlot.CropB
expectAssertion("wrong harvest target: collider-a", assertScene, wrongScene, bakedMesh)
print("PASS assertion controls catch wrong report path, protected mesh and retargeted reference")

local function normalizedReport(report)
    -- The logical report includes all fields except the encoding-dependent final SHA and size.
    -- Each apply checks those fields against its own bytes before this comparison.
    local normalized = table.clone(report)
    normalized.after = table.clone(report.after)
    normalized.after.sha256 = nil
    normalized.after.bytes = nil
    return serde.encode("json", normalized)
end

assert(audit.after.normalizedSha256 == applied.after.normalizedSha256, "audit and apply disagree on normalized place")
local appliedAgain = success("apply", dir .. "/repeat.json")
knownGood = assertPublished(appliedAgain)
assert(normalizedReport(appliedAgain) == normalizedReport(applied), "rerun changed normalized report")
print("PASS audit/apply normalized place and repeated apply reports agree")

local function assertRejected(input, bytes, phase)
    fs.writeFile(input, bytes)
    local result, report = run("apply", input, reportPath)
    assert(result.code == 1 and report.result == "rejected" and report.mode == "apply", result.stdout .. result.stderr)
    assert(report.provenance.rawSha256 == sha(bytes) and report.provenance.rawBytes == #bytes, "rejection report is stale")
    assert(report.validation[phase] == "failed" and report.validation.publication == "not_run"
        and report.after == nil and report.counts.accepted == 0, "rejected input advanced past " .. phase)
    assert(fs.readFile(final) == knownGood, "rejected input changed the known-good final")
    fs.writeFile(input .. ".json", fs.readFile(reportPath))
    return report
end

-- Keep the second input distinct from the output to exercise eligibility, not path guards.
local alreadyApplied = assertRejected(dir .. "/already-applied.rbxl", knownGood, "eligibility")
assert(alreadyApplied.validation.input == "passed" and alreadyApplied.candidates["1"].status == "rejected"
    and alreadyApplied.candidates["1"].reason == "input already uses the replacement asset")
assert(#raw > 40 and raw:sub(1, 8) == "<roblox!")
-- Keep the 32-byte binary header and truncate partway through the first chunk header.
local corrupt = assertRejected(dir .. "/truncated.rbxl", raw:sub(1, 40), "input")
assert(corrupt.validation.eligibility == "not_run" and corrupt.counts.candidates == 0)
local recovered = success("apply", reportPath)
assertPublished(recovered)
assert(normalizedReport(recovered) == normalizedReport(applied), "recovery did not publish a matching success report")
assert(fs.readFile(fixture) == raw and fs.readFile(built) == builtBytes, "a run modified the source")
print("PASS transformed and truncated inputs exit 1, preserve the final, and allow a clean retry")
