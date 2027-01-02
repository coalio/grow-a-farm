local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local place = roblox.deserializePlace(fs.readFile(process.args[1] or "dist/six-farm-graybox.rbxl"))
local world = assert(place.Workspace:FindFirstChild("SixFarmGraybox"))
local plaza = assert(world:FindFirstChild("Plaza"))
local starts = 0
for _, object in world:GetDescendants() do
    if object:IsA("SpawnLocation") then
        assert(object == plaza.ReviewStart, "a reusable slot was serialized as an engine start")
        starts += 1
    end
end
assert(starts == 1, "expected the one provisional ReviewStart")
local scripts = place:FindFirstChild("ServerScriptService")
local arrival = scripts and scripts:FindFirstChild("FountainArrival")
assert(arrival and arrival:IsA("Script") and not arrival.Disabled and #arrival.Source > 0,
    "one provisional engine start; six-slot arrival authority missing")
local starter = assert(place:FindFirstChild("StarterPlayer"))
local clientScripts = assert(starter:FindFirstChild("StarterPlayerScripts"))
local readiness = clientScripts:FindFirstChild("FountainReadiness")
assert(readiness and readiness:IsA("LocalScript") and not readiness.Disabled and #readiness.Source > 0,
    "client arrival readiness missing")
local camera = clientScripts:FindFirstChild("FountainCamera")
assert(camera and camera:IsA("LocalScript") and not camera.Disabled and #camera.Source > 0,
    "review camera bootstrap missing")
local module = camera:FindFirstChild("isometric-camera")
assert(module and module:IsA("ModuleScript") and #module.Source > 0, "review camera module missing")
local runtime = "dist/six-farm-graybox-runtime/"
assert(camera.Source == fs.readFile(runtime .. "review/fountain-spawn-ring/FountainCamera.client.luau"),
    "camera bootstrap Source differs from the compiled review entry")
assert(module.Source == fs.readFile(runtime .. "client/controllers/camera/isometric-camera.luau"),
    "camera ModuleScript Source differs from the compiled game module")
assert(not place.Players.CharacterAutoLoads, "the engine can still auto-spawn at ReviewStart")
assert(place.Workspace.StreamingEnabled
    and place.Workspace.StreamingIntegrityMode == roblox.Enum.StreamingIntegrityMode.MinimumRadiusPause,
    "review place needs streaming integrity for the arrival area")
assert(not place.Workspace:FindFirstChild("Field"), "production world leaked into review")
for _, instance in place:GetDescendants() do
    if instance:IsA("LuaSourceContainer") then
        assert(instance == arrival or instance == readiness or instance == camera or instance == module,
            "unexpected review code at " .. instance:GetFullName())
    end
    assert(not instance:IsA("RemoteEvent") and not instance:IsA("RemoteFunction"), "unexpected review transport")
end

local baseline = roblox.deserializePlace(fs.readFile(process.args[2] or "dist/six-farm-graybox-one-start.rbxl"))
local serde = require("@lune/serde")
local function sha(data) return serde.hash("sha256", data) end
local pinned = fs.readFile(process.args[2] or "dist/six-farm-graybox-one-start.rbxl")
assert(sha(pinned) == "2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43", "wrong frozen one-start input")
assert(sha(roblox.serializeModel({world})) == sha(roblox.serializeModel({baseline.Workspace.SixFarmGraybox})),
    "accepted serialized world geometry or metadata changed")

local probe = require("../six-farm-graybox/physical")(world)
local V = roblox.Vector3.new
local markers = plaza.Slots
local water = plaza.Water
local land = world:FindFirstChild("Terrain")
local footprint = plaza.FountainFootprint
local halfWidth = 2.5
local envelopeRadius = halfWidth * math.sqrt(2)
local function horizontal(v) return V(v.X, 0, v.Z) end

-- Bounds of serialized motor-route curbs and traversable crossing surfaces.
local traffic = {}
for _, part in land:GetDescendants() do
    if part:IsA("BasePart") and (part.Name:match("^Curb%-[CTPL]%-") or part.Name:match("^Crossing%-[CT]%-")) then
        local frame, half = part.CFrame, part.Size / 2
        local u, v, w = frame.RightVector, frame.UpVector, frame.LookVector
        local x = math.abs(u.X)*half.X + math.abs(v.X)*half.Y + math.abs(w.X)*half.Z
        local z = math.abs(u.Z)*half.X + math.abs(v.Z)*half.Y + math.abs(w.Z)*half.Z
        table.insert(traffic, {frame.X, frame.Z, x, z})
    end
end
assert(#traffic > 0, "missing serialized vehicle-route surfaces")

assert(#markers:GetChildren() == 6, "review slots no longer number six")
for i = 0, 5 do
    local slot = markers["Slot-" .. i]
    local center = slot:GetAttribute("GroundAnchor")
    local look = slot.CFrame.LookVector
    assert(slot:GetAttribute("Slot") == i and slot.Face.Text.Text == tostring(i) and not slot.CanCollide)
    assert(center.Y == 0 and horizontal(slot.CFrame.Position - center).Magnitude < .001)
    assert(look:Dot(horizontal(center - footprint.CFrame.Position).Unit) > .9999)
    local surfaces = {}
    local frame = roblox.CFrame.lookAt(center, center + look)
    for x = -halfWidth, halfWidth, .5 do
        for z = -halfWidth, halfWidth, .5 do
            local at = frame:PointToWorldSpace(V(x, 0, z))
            local surface = probe(at.X, at.Z, center.Y, slot.Name .. " arrival")
            assert(surface.Name:match("^Ring%-") or surface.Name:match("^Plaza%-"), "arrival overlaps a vehicle or non-plaza surface")
            surfaces[surface.Name] = true
        end
    end
    for step = 0, 8, .5 do
        for _, offset in {-1.5, 0, 1.5} do
            local at = center + look*step + frame.RightVector*offset
            local surface = probe(at.X, at.Z, 0, slot.Name .. " outward")
            assert(surface.Name:match("^Ring%-") or surface.Name:match("^Plaza%-") or surface.Name:match("^Arm%-"),
                "outward walk enters a non-public surface")
        end
    end
    local waterClearance = horizontal(center - water.CFrame.Position).Magnitude - water.Size.Y / 2 - envelopeRadius
    local closest = math.huge
    for j = 0, 5 do
        if j ~= i then
            closest = math.min(closest, (markers["Slot-" .. j]:GetAttribute("GroundAnchor") - center).Magnitude)
        end
    end
    local trafficClearance = math.huge
    for _, bounds in traffic do
        local x, z, halfX, halfZ = table.unpack(bounds)
        local dx = math.max(0, math.abs(center.X - x) - halfX)
        local dz = math.max(0, math.abs(center.Z - z) - halfZ)
        trafficClearance = math.min(trafficClearance, math.sqrt(dx*dx + dz*dz) - envelopeRadius)
    end
    local names = {}
    for name in surfaces do table.insert(names, name) end
    table.sort(names)
    assert(waterClearance > 0 and trafficClearance > 0 and closest > envelopeRadius * 2, slot.Name .. " envelope overlap")
    print(("%s center (%.3f, %.3f, %.3f) face (%.3f, %.3f, %.3f) on %s; water %.3f; vehicle proxy %.3f; nearest avatar centers %.3f; envelope gap %.3f"):format(
        slot.Name, center.X, center.Y, center.Z, look.X, look.Y, look.Z, table.concat(names, ", "),
        waterClearance, trafficClearance, closest, closest - 2 * envelopeRadius))
end
print("PASS exact frozen world, isolated arrival, readiness and camera mounts, six supported outward arrivals and clear escape probes")

for _, path in {"dist/raw/grow-a-farm.rbxl", "dist/grow-a-farm.rbxl"} do
    local contents = fs.readFile(path)
    assert(sha(contents) == "96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258",
        "unexpected production place bytes at " .. path)
    local production = roblox.deserializePlace(contents)
    for _, instance in production:GetDescendants() do
        assert(instance.Name ~= arrival.Name and instance.Name ~= readiness.Name and instance.Name ~= camera.Name
            and instance.Name ~= world.Name,
            "review runtime or scene leaked into " .. path)
    end
end
print("PASS raw and final wheat bytes and explicit review-runtime exclusion")
