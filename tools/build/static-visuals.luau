local roblox = require("@lune/roblox")
local contract = require("./static-visual-contract")
local invariants = require("./place-invariants")

local visuals = {}
local tag = "BatchableStatic"
local sourceKey = "StaticVisualSourceId"
local chunkKey = "StaticVisualChunkId"

local function attributesAreReservedOnly(instance)
    for name in instance:GetAttributes() do
        assert(name == sourceKey or name == chunkKey, "unsupported source attribute: " .. name)
    end
end

local allowedProperties = {
    Anchored = true, AttributesSerialize = true, AudioCanCollide = true, CanCollide = true,
    CanQuery = true, CanTouch = true, CastShadow = true, CFrame = true, Color3uint8 = true,
    DoubleSided = true, EnableFluidForces = true, InitialSize = true, Material = true,
    MeshContent = true, Name = true, PivotOffset = true, Reflectance = true, RenderFidelity = true,
    Tags = true, TextureContent = true, Transparency = true, size = true,
}

local function validateLeaf(part)
    assert(part.ClassName == "MeshPart" and #part:GetChildren() == 0,
        "expected a childless MeshPart")
    assert(part.Name:match("^[%w_ .-]+$"), "unsupported MeshPart name")
    assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery
        and not part.AudioCanCollide and not part.EnableFluidForces and part.CollisionGroup == "Default",
        "MeshPart must be anchored and non-interacting")
    assert(not part.HasSkinnedMesh and not part.HasJointOffset, "skinned meshes and joint offsets are unsupported")
    assert(part.Archivable, "MeshPart must be archivable")
    assert(contract.validMeshUri(part.MeshContent.Uri), "invalid MeshContent asset reference")
    local texture = part.TextureContent
    assert(texture.Object == nil and (texture.Uri == nil or contract.validMeshUri(texture.Uri)), "invalid texture asset reference")
    local size = part.Size
    assert(size.X > 0 and size.X <= 64 and size.Y > 0 and size.Y <= 64 and size.Z > 0 and size.Z <= 64,
        "MeshPart must fit within 64 studs on each axis")
    for _, value in {part.CFrame:GetComponents()} do
        assert(value == value and math.abs(value) < math.huge, "non-finite MeshPart transform")
    end

    -- Fail closed on explicit properties outside the v1 authoring contract.
    -- Lune re-encodes this childless MeshPart with one line per property header.
    for property in roblox.serializeModel({part}, true):gmatch('\n      <[%w]+ name="([^"]+)"') do
        assert(allowedProperties[property], "unsupported serialized MeshPart property: " .. property)
    end
end

local matching = {
    "Size", "InitialSize", "PivotOffset", "Material", "Color", "Reflectance",
    "Transparency", "DoubleSided", "CastShadow", "RenderFidelity",
}

local function planOne(place, item, entries, assets, seen)
    local part = item.instance
    local sourceId, chunkId = item.record.sourceId, item.record.chunkId
    assert(part:HasTag(tag), "static visual attributes without BatchableStatic")
    assert(contract.validId(sourceId) and contract.validId(chunkId), "missing or malformed source/chunk ID")
    assert(seen[sourceId] == 1, "ambiguous source ID: " .. sourceId)
    local entry = entries[sourceId]
    assert(entry, "unknown opted-in source: " .. sourceId)
    assert(chunkId == entry.chunkId, "chunk ID differs from manifest")

    local asset = assets[entry.replacementId]
    assert(asset, "unknown replacement catalog ID: " .. entry.replacementId)
    assert(asset.mesh ~= entry.mesh, "replacement must differ from source mesh")
    local parent = part.Parent
    assert(parent and parent.ClassName == "Folder" and parent.Parent == place.Workspace
        and #parent:GetTags() == 0 and next(parent:GetAttributes()) == nil,
        "expected an unmarked Folder directly under Workspace")
    assert(invariants.resolve(place, item.record.path) == part, "unresolvable source path")
    assert(#part:GetTags() == 1, "additional tags are unsupported on the opted-in visual")
    attributesAreReservedOnly(part)
    validateLeaf(part)
    assert(part.MeshContent.Uri ~= asset.mesh, "input already uses the replacement asset")
    assert(part.MeshContent.Uri == entry.mesh, "source MeshContent differs from manifest")

    local model = asset.model
    assert(model.root, model.error)
    local replacement = model.root
    validateLeaf(replacement)
    assert(#replacement:GetTags() == 0 and next(replacement:GetAttributes()) == nil,
        "replacement tags and attributes are unsupported")
    assert(replacement.CFrame == roblox.CFrame.identity, "replacement must be authored at local origin")
    for _, property in matching do
        assert(part[property] == replacement[property], "incompatible replacement property: " .. property)
    end
    assert(part.TextureContent.Uri == replacement.TextureContent.Uri, "incompatible replacement texture")
    assert(replacement.MeshContent.Uri == asset.mesh, "replacement MeshContent differs from catalog")

    local record = item.record
    record.sourceMesh = entry.mesh
    record.replacementId = entry.replacementId
    record.replacementMesh = asset.mesh
    record.replacementModel = asset.filename
    record.replacementModelSha256 = model.sha256
    record.texture = part.TextureContent.Uri
    item.replacement = replacement.MeshContent
end

-- Inspect serialized references exposed by the pinned reflection database.
-- Keep the source Instance in place even after proving the visual is unreferenced.
local function rejectReferences(instances, candidates)
    local db = roblox.getReflectionDatabase()
    local propertiesByClass = {}
    for _, instance in instances do
        local properties = propertiesByClass[instance.ClassName]
        if not properties then
            properties = {}
            local descriptor = db:GetClass(instance.ClassName)
            assert(descriptor, "unknown reflected class: " .. instance.ClassName)
            while descriptor do
                for name, prop in descriptor.Properties do
                    if name ~= "Parent" and (prop.Datatype == "Ref" or prop.Datatype == "Content") then
                        properties[name] = prop.Datatype
                    end
                end
                descriptor = if descriptor.Superclass then db:GetClass(descriptor.Superclass) else nil
            end
            propertiesByClass[instance.ClassName] = properties
        end
        for name, datatype in properties do
            -- Lune synthesizes these Workspace engine objects on read. Their
            -- roles cannot reference a MeshPart, so avoid materializing them.
            if instance.ClassName == "Workspace" and (name == "CurrentCamera" or name == "Terrain") then
                continue
            end
            local value = instance[name]
            if value ~= nil and datatype == "Content" then
                value = value.Object
            end
            local item = value and candidates[value]
            if item then
                local reason = "serialized reference from " .. instance:GetFullName() .. "." .. name
                if item.record.reason == nil or reason < item.record.reason then
                    item.record.reason = reason
                end
            end
        end
    end
end

local function message(detail)
    return (tostring(detail):gsub("^.-:%d+: ", ""))
end

function visuals.plan(place, entries, assets, records)
    local seen, items, candidates = {}, {}, {}
    local instances = place:GetDescendants()
    table.insert(instances, place)
    for _, instance in instances do
        local sourceId = instance:GetAttribute(sourceKey)
        local chunkId = instance:GetAttribute(chunkKey)
        if instance:HasTag(tag) or sourceId ~= nil or chunkId ~= nil then
            local record = {
                sourceId = if type(sourceId) == "string" then sourceId else nil,
                chunkId = if type(chunkId) == "string" then chunkId else nil,
                path = invariants.path(instance),
                class = instance.ClassName,
            }
            local item = {record = record, instance = instance}
            table.insert(items, item)

            if contract.validId(sourceId) then
                seen[sourceId] = (seen[sourceId] or 0) + 1
            end
            candidates[instance] = item
        end
    end
    for sourceId, entry in entries do
        if not seen[sourceId] then
            table.insert(records, {
                sourceId = sourceId, chunkId = entry.chunkId, status = "rejected",
                reason = "manifest source has no opted-in instance",
            })
        end
    end
    for _, item in items do
        local ok, detail = pcall(planOne, place, item, entries, assets, seen)
        if not ok then
            item.record.reason = message(detail)
        end
        table.insert(records, item.record)
    end
    if #items > 0 then
        rejectReferences(instances, candidates)
    end

    local rejected = false
    for _, record in records do
        if record.reason then
            record.status = "rejected"
            rejected = true
        end
    end
    if rejected then
        return nil
    end
    return items
end

function visuals.apply(items)
    for _, item in items do
        item.instance.MeshContent = item.replacement
    end
end

function visuals.restore(reopened, items)
    for _, item in items do
        local record = item.record
        local part = invariants.resolve(reopened, record.path)
        assert(part.MeshContent.Uri == record.replacementMesh, "reopened replacement mesh differs")
        part.MeshContent = roblox.Content.fromUri(record.sourceMesh)
    end
end

return visuals
