-- Read-only extraction from the exact accepted place. The seed is an
-- unparented-to-disk Part in this process's deserialized copy.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local args = require("@lune/process").args
local V = roblox.Vector3.new

local accepted = "2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43"
local bytes = fs.readFile(assert(args[1], "graybox path required"))
assert(serde.hash("sha256", bytes) == accepted, "graybox bytes differ from COA-31")
local place = roblox.deserializePlace(bytes)
local world = assert(place.Workspace:FindFirstChild("SixFarmGraybox"), "missing serialized world")
assert(#args <= 2, "expected a place path and optional obstruction spec")

local function vector(v)
    return {v.X, v.Y, v.Z}
end

local function mark(part)
    assert(part:IsA("BasePart") and not part.CanCollide, part:GetFullName())
    return {position = vector(part.CFrame.Position), look = vector(part.CFrame.LookVector), size = vector(part.Size)}
end

local function fenceTransform(part)
    assert(part:IsA("BasePart"), part:GetFullName())
    local frame = part.CFrame
    return {name = part:GetFullName(), position = vector(frame.Position), size = vector(part.Size),
        right = vector(frame.RightVector), up = vector(frame.UpVector), look = vector(frame.LookVector),
        canCollide = part.CanCollide}
end

local seed
if args[2] then
    local spec = serde.decode("json", args[2])
    assert(spec.name:match("^COA53[%w_]+$") and #spec.size == 3 and #spec.center == 3, "invalid obstruction spec")
    seed = roblox.Instance.new("Part")
    seed.Name = spec.name
    seed.Size = V(table.unpack(spec.size))
    seed.CFrame = roblox.CFrame.new(table.unpack(spec.center))
    seed.Anchored = true
    seed.CanCollide = true
    seed.Parent = world
end

local function describe(part, kind)
    local frame, half = part.CFrame, part.Size / 2
    local function at(x, y, z)
        return vector(frame:PointToWorldSpace(V(x, y, z)))
    end
    local vertices = {}
    if part:IsA("Part") and part.Shape == roblox.Enum.PartType.Cylinder then
        assert(math.abs(frame.RightVector.Y) > .99999, "expected upright cylinder: " .. part:GetFullName())
        -- The analytic cylinder stays inside this circumscribed prism.
        local count = 128
        local inflate = 1 / math.cos(math.pi / count)
        for j = 1, count do
            local a = j * 2 * math.pi / count
            for _, side in {-1, 1} do
                table.insert(vertices, at(side * half.X, half.Y * inflate * math.cos(a), half.Z * inflate * math.sin(a)))
            end
        end
    else
        local block = part:IsA("Part") and part.Shape == roblox.Enum.PartType.Block
        local wedge = part:IsA("WedgePart")
        assert(block or wedge, "unsupported collidable primitive: " .. part:GetFullName())
        for _, sx in {-1, 1} do
            for _, sy in {-1, 1} do
                for _, sz in {-1, 1} do
                    if block or sy < 0 or sz > 0 then
                        table.insert(vertices, at(sx * half.X, sy * half.Y, sz * half.Z))
                    end
                end
            end
        end
    end
    return {name = part:GetFullName(), kind = kind, vertices = vertices}
end

local solids, figures, controls, slots = {}, {}, {}, {}
local terrain = assert(world:FindFirstChild("Terrain"), "missing serialized terrain folder")
for _, object in world:GetDescendants() do
    if object:IsA("BasePart") and object.CanCollide and object ~= seed then
        local kind = "obstacle"
        if object:IsDescendantOf(terrain) then
            kind = object.Name:match("^(.-)%-%d") or object.Name
        end
        local solid = describe(object, kind)
        table.insert(solids, solid)
    end
end

for _, plot in world.Plots:GetChildren() do
    local frame = plot:GetAttribute("PlotFrame")
    local id = plot:GetAttribute("PlotId")
    local row = {
        id = id, name = plot.Name, pivot = vector(frame.Position),
        right = vector(frame.RightVector), inward = vector(frame.LookVector),
        up = vector(frame.UpVector), marks = {}, paths = {}, sites = {}, fences = {},
    }
    for _, part in plot.Marks:GetChildren() do
        row.marks[part.Name] = row.marks[part.Name] or {}
        table.insert(row.marks[part.Name], mark(part))
    end
    for _, group in plot.Paths:GetChildren() do
        row.paths[group.Name] = {}
        for _, part in group:GetChildren() do
            row.paths[group.Name][part.Name] = mark(part)
        end
    end
    for _, site in plot.Sites:GetChildren() do
        local siteMarks = {}
        for key, value in site:GetAttributes() do
            if typeof(value) == "Vector3" then
                siteMarks[key] = vector(value)
            end
        end
        row.sites[site.Name] = siteMarks
    end
    for _, part in plot.Fences:GetChildren() do
        table.insert(row.fences, fenceTransform(part))
    end
    table.sort(row.fences, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        if a.position[2] ~= b.position[2] then return a.position[2] < b.position[2] end
        if a.position[1] ~= b.position[1] then return a.position[1] < b.position[1] end
        return a.position[3] < b.position[3]
    end)
    table.insert(figures, row)
end

for _, branch in {"N", "S"} do
    controls[branch] = {}
    for _, part in world.Circulation[branch]:GetChildren() do
        controls[branch][part.Name] = controls[branch][part.Name] or {}
        table.insert(controls[branch][part.Name], mark(part))
    end
end
controls.lanes = {}
for _, part in world.Circulation:GetChildren() do
    if part:IsA("BasePart") and part.Name:match("^[CT]%-") then
        controls.lanes[part.Name] = controls.lanes[part.Name] or {}
        table.insert(controls.lanes[part.Name], mark(part))
    end
end
for k = 0, 5 do
    table.insert(slots, vector(world.Plaza.Slots["Slot-" .. k]:GetAttribute("GroundAnchor")))
end
table.sort(figures, function(a, b) return a.id < b.id end)
print(serde.encode("json", {
    sha256 = accepted, solids = solids, plots = figures, slots = slots, controls = controls,
    seed = if seed then describe(seed, "obstacle") else nil,
}))
