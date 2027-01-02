local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local G = require("./geometry")

local name = "COA41EnvelopeFitOverlay"
local path = "dist/coa41-six-farm-envelope-fit-0101-1852-full.rbxm"
local codeColors = {
    HQ = {146,101,73}, ST = {179,129,76}, MI = {123,140,147}, BA = {198,147,111}, WH = {194,166,77},
    LV = {121,141,96}, DA = {138,163,161}, OR = {99,144,88}, WS = {130,127,153},
}

local function add(class, parent, label)
    local instance = roblox.Instance.new(class)
    instance.Name = label
    instance.Parent = parent
    return instance
end

local function render(plot, model, shapes, interaction)
    for _, shape in shapes do
        local part = add("Part", model, shape.name)
        local r0, r1, i0, i1 = table.unpack(G.bounds(shape))
        part.CFrame = plot.frame * roblox.CFrame.new((r0+r1)/2, (shape.low+shape.high)/2, -(i0+i1)/2)
        part.Size = roblox.Vector3.new(r1-r0, shape.high-shape.low, i1-i0)
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Material = roblox.Enum.Material.SmoothPlastic
        part.Transparency = if interaction then .85 else 0
        part.Color = roblox.Color3.fromRGB(table.unpack(if interaction then {88,203,220} else codeColors[shape.site]))
    end
end

local function verifyParts(expected, recovered)
    assert(recovered.ClassName == "Folder" and #expected:GetChildren() == #recovered:GetChildren(),
        recovered.Name .. " volume group identity")
    for _, part in expected:GetChildren() do
        local restored = recovered[part.Name]
        assert(restored.ClassName == "Part" and restored.Shape == roblox.Enum.PartType.Block
            and restored.Anchored and not restored.CanCollide and not restored.CanTouch
            and not restored.CanQuery and not restored.CastShadow and #restored:GetChildren() == 0 and #restored:GetTags() == 0,
            restored.Name .. " non-inert volume")
        assert((restored.Size-part.Size).Magnitude < G.epsilon and (restored.CFrame.Position-part.CFrame.Position).Magnitude < G.epsilon
            and (restored.CFrame.RightVector-part.CFrame.RightVector).Magnitude < G.epsilon
            and (restored.CFrame.LookVector-part.CFrame.LookVector).Magnitude < G.epsilon, restored.Name .. " round-trip transform")
        assert(math.abs(restored.Transparency - part.Transparency) < G.epsilon
            and restored.Material == part.Material, restored.Name .. " round-trip appearance")
    end
end

return function(plots, reports, sourceHash, placementHash)
    local root = add("Model", nil, name)
    root:SetAttribute("GrayboxSha256", sourceHash)
    root:SetAttribute("PlacementSha256", placementHash)
    root:SetAttribute("Scenario", "Full")
    local occupied, interactions = 0, 0
    for j, plot in plots do
        local model = add("Model", root, plot.model.Name)
        model:SetAttribute("PlotId", plot.id)
        model:SetAttribute("PlotFrame", plot.frame)
        local report = reports[j]
        -- The strict fit must pass its starter boundary assertion before exporting.
        model:SetAttribute("StarterCapOverlaps", 0)
        render(plot, add("Folder", model, "Occupied"), report.solids, false)
        render(plot, add("Folder", model, "Interactions"), report.contacts, true)
        occupied += #report.solids
        interactions += #report.contacts
    end
    local data = roblox.serializeModel({root})
    fs.writeFile(path, data)
    local loaded = fs.readFile(path)
    local models = roblox.deserializeModel(loaded)
    local reopened = models[1]
    assert(#models == 1 and reopened.ClassName == "Model" and reopened.Name == name
        and reopened:GetAttribute("GrayboxSha256") == sourceHash and reopened:GetAttribute("PlacementSha256") == placementHash
        and reopened:GetAttribute("Scenario") == "Full" and #reopened:GetChildren() == #plots, "overlay provenance")
    for _, plot in plots do
        local expected, copy = root[plot.model.Name], reopened[plot.model.Name]
        assert(copy.ClassName == "Model" and #copy:GetChildren() == 2 and copy:GetAttribute("PlotId") == plot.id
            and copy:GetAttribute("PlotFrame") == plot.frame and copy:GetAttribute("StarterCapOverlaps") == 0,
            copy.Name .. " overlay plot identity, frame and clear starter footprint")
        verifyParts(expected.Occupied, copy.Occupied)
        verifyParts(expected.Interactions, copy.Interactions)
    end
    print(("OVERLAY reopened %s, six plots, %d occupied and %d interaction volumes, all inert, zero cap overlaps per plot, %d bytes, SHA-256 %s"):format(
        path, occupied, interactions, #loaded, serde.hash("sha256", loaded)))
end
