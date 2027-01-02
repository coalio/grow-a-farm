local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local tolerance = 0.001
local function near(actual, expected, name)
    local delta = actual - expected
    local magnitude = if type(delta) == "number" then math.abs(delta) else delta.Magnitude
    assert(magnitude < tolerance, string.format("%s expected %s, got %s", name, tostring(expected), tostring(actual)))
end

local function at(x, y, z)
    return roblox.Vector3.new(x, y, z)
end

local function open(path)
    return roblox.deserializePlace(fs.readFile(path))
end

local function requireChild(parent, name, class)
    local child = parent:FindFirstChild(name)
    assert(child and (not class or child:IsA(class)), "missing " .. name .. " in " .. parent:GetFullName())
    return child
end

local function isolation(place)
    local world = requireChild(place.Workspace, "SixFarmGraybox", "Folder")
    assert(place.Workspace.StreamingEnabled, "review streaming disabled")
    assert(not place.Workspace:FindFirstChild("Field"), "production field in review place")
    local spawnCount = 0
    local classes = { DataModel = true, Workspace = true, Lighting = true, Folder = true, Model = true,
        Part = true, WedgePart = true, SpawnLocation = true, Attachment = true, SurfaceGui = true, TextLabel = true }
    for _, instance in place:GetDescendants() do
        assert(classes[instance.ClassName] and #instance:GetTags() == 0, "non-inert instance " .. instance:GetFullName())
        if instance:IsA("BasePart") then
            assert(instance:IsDescendantOf(world) and instance.Anchored and not instance.CanTouch and not instance.CastShadow,
                "non-inert part " .. instance:GetFullName())
        end
        if instance:IsA("SpawnLocation") then
            spawnCount += 1
        end
    end
    assert(spawnCount == 1, "expected exactly one safe review start")
    return world
end

local function plaza(world)
    local town = requireChild(world, "Plaza", "Model")
    local start = requireChild(town, "ReviewStart", "SpawnLocation")
    assert(start.Enabled and start.Neutral and start.Duration == 0 and not start.AllowTeamChangeOnTouch, "unsafe review start")
    near(start.CFrame.Position, at(16, -0.1, 0), "review start position")
    near(start.CFrame.LookVector, at(1, 0, 0), "review start facing")
    near(start.Size, at(3, 0.2, 3), "review start footprint")
    local fountain = requireChild(town, "FountainFootprint", "Part")
    near(fountain.CFrame.Position, at(0, 0.75, 0), "plinth centre")
    near(fountain.Size, at(1.5, 14, 14), "plinth dimensions")
    local slots = requireChild(town, "Slots")
    assert(#slots:GetChildren() == 6, "expected six review markers")
    for k = 0, 5 do
        local marker = requireChild(slots, "Slot-" .. k, "Part")
        local direction = at(math.cos(k * math.pi / 3), 0, math.sin(k * math.pi / 3))
        near(marker.CFrame.Position, direction * 16 + at(0, 0.015, 0), marker.Name)
        near(marker.CFrame.LookVector, direction, marker.Name .. " outward")
        assert(not marker.CanCollide, "slot is an obstacle")
        local label = requireChild(requireChild(marker, "Face", "SurfaceGui"), "Text", "TextLabel")
        assert(label.Text == tostring(k), "wrong slot numeral")
    end
    for _, x in {-19, 19} do
        for _, z in {-17, 17} do
            local suffix = (if z < 0 then "N" else "S") .. (if x < 0 then "W" else "E")
            local bench = requireChild(town, "S1-" .. suffix, "Part")
            local front = -at(x, 0, z).Unit
            near(bench.CFrame.Position, at(x, 1.5, z), "S1 centre")
            near(bench.Size, at(6, 3, 2), "S1 envelope")
            near(-bench.CFrame.LookVector, front, "S1 signed front")
            near(bench.CFrame.RightVector, at(front.Z, 0, -front.X), "S1 tangent")
            near(math.sqrt(650) - bench.Size.Z / 2 - 19.5, 4.995097568, "S1 ring clearance")
        end
    end
end

local function grade(world)
    local probe = require("./physical")(world)
    probe(16, 0, 0, "slot 0")
    probe(96, -287, -0.25, "east car road recess")
    probe(100.75, -372, 0.1, "0.5-stud outside curb")
    probe(101.06, -372, 0, "verge outside curb")
    probe(-100.75, -342, 0, "flush curb cut at Birch stripe")
    probe(-96, -342, 0, "Birch stripe")
    probe(-96, -347, -0.125, "Birch ramp")
    probe(-96, -348.51, -0.25, "Birch ramp join")
    probe(0, -504, 0, "north car table")
    probe(0, -544, 0, "north freight table")
    probe(0, 504, 0, "south car table")
    probe(0, 544, 0, "south freight table")
    probe(97, 350, 0, "Willow stripe across road")
    probe(434, 36, -0.25, "middle freight lane")
    probe(0, 563, 0, "outer sidewalk return")
end

local function proveRejection(path, name, mutation, check, expected)
    local sample = open(path)
    mutation(sample.Workspace.SixFarmGraybox)
    local reopened = roblox.deserializePlace(roblox.serializePlace(sample))
    local ok, message = pcall(check, reopened)
    assert(not ok and tostring(message):find(expected,1,true), name .. " negative control did not reject as expected: " .. tostring(message))
    print("PASS mutated place rejected " .. name)
end

local function controls(path)
    proveRejection(path,"reversed S1",function(world)
        local seat=world.Plaza["S1-NE"]
        seat.CFrame *= roblox.CFrame.Angles(0,math.pi,0)
    end,function(place)
        plaza(isolation(place))
    end,"S1 signed front")
    proveRejection(path,"missing flush road surface",function(world)
        local covering=require("./physical")(world)(.37,-504.3,0,"north table")
        assert(covering.Name:find("^Crossing%-C"),"north table probe did not select its physical roadway")
        covering:Destroy()
    end,function(place)
        require("./physical")(place.Workspace.SixFarmGraybox)(.37,-504.3,0,"north table")
    end,"north table floor")
    proveRejection(path,"collider in F approach",function(world)
        local post=world.Plots["6 Willow"].Fences["FieldPost-1"]
        post.CFrame += at(-4,0,0)
    end,function(place)
        local pos=require("./plots").position({"Willow",124.5,350},-21.2,145)
        require("./physical")(place.Workspace.SixFarmGraybox)(pos.X,pos.Z,0,"F throat")
    end,"F throat clearance")
    local signCheck = require("./plots").checkSignClearances
    local function signClearances(place)
        signCheck(place.Workspace.SixFarmGraybox)
    end
    proveRejection(path,"gate label behind fence",function(world)
        local board = world.Plots["1 Birch"].Signs.Gate
        board.CFrame += at(0,-2,0)
    end,signClearances,"1 Birch gate label obscured by fence-right-1")
    proveRejection(path,"fork sign in crossing sightline",function(world)
        local board = world.Circulation.EastFork
        board.CFrame += at(30,0,-11.7)
    end,signClearances,"EastFork obstructs 18-stud sight triangle at 5 Stone")
    proveRejection(path,"direction chevron over hold",function(world)
        local marks = world.Plots["1 Birch"].Marks
        for _, label in {"P-StraightDirection-1","P-StraightDirection-2"} do
            marks[label].CFrame += at(0,0,-6.5)
        end
    end,signClearances,"1 Birch chevron overlaps P-Hold")
    proveRejection(path,"delivery spur over exclusion label",function(world)
        local label = world.Plots["6 Willow"].Marks["D-Closed"]
        label.CFrame += at(0,-.034,0)
    end,signClearances,"6 Willow delivery spur obscures D CLOSED")
    proveRejection(path,"exit chevron across yield triangle",function(world)
        local marks = world.Plots["1 Birch"].Marks
        for _, label in {"P-ExitDirection-1","P-ExitDirection-2"} do
            marks[label].CFrame += at(3,0,-3)
        end
    end,signClearances,"1 Birch chevron overlaps P-MergeYield-2")
    proveRejection(path,"collider at nominal bay edge",function(world)
        local post=world.Plots["2 Bramble"].Fences["FieldPost-1"]
        local location=require("./plots").position({"Bramble",-144.5,-12},92.269,-11.636,1.25)
        post.CFrame = roblox.CFrame.new(location)
    end,function(place)
        local location=require("./plots").position({"Bramble",-144.5,-12},92.269,-11.636)
        require("./physical")(place.Workspace.SixFarmGraybox)(location.X,location.Z,-.25,"P nominal bay edge")
    end,"P nominal bay edge clearance")
    proveRejection(path,"runtime script",function(world)
        roblox.Instance.new("Script").Parent = world
    end,isolation,"non-inert instance")
end

local path = process.args[1] or "dist/six-farm-graybox.rbxl"
local place = open(path)
local world = isolation(place)
local plots = require("./plots")
if process.args[2] == "bay-surfaces" then
    require("./bands")(world)
    print("PASS serialized bay surfaces and travel widths")
    return
elseif process.args[2] == "sign-clearances" then
    plots.checkSignClearances(world)
    print("PASS serialized sign and marking clearances")
    return
end
plaza(world)
grade(world)
plots.check(world)
plots.checkSignClearances(world)
require("./circulation")(world)
require("./bands")(world)
require("./routes")(world)
print("PASS serialized safe start, two full circulation systems, six keyed plots and clear route bands")
controls(path)

local counts = {}
for _, instance in place:GetDescendants() do
    counts[instance.ClassName] = (counts[instance.ClassName] or 0)+1
end
local classes = {}
for name in counts do
    table.insert(classes,name)
end
table.sort(classes)
for _, name in classes do
    print(("%s %d"):format(name,counts[name]))
end
print(("Review SHA-256 %s"):format(require("@lune/serde").hash("sha256",fs.readFile(path))))
