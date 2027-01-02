local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local p = require("./parts")
local V, cf = p.V, p.cf
local serde = require("@lune/serde")

local root = p.add(nil, "Folder", "SixFarmGraybox")
require("./surfaces")(root, serde.decode("json", fs.readFile("dist/six-farm-graybox-input/surfaces.json")))
local town = p.add(root, "Model", "Plaza")

p.disk(town, "FountainFootprint", 0, 0.75, 0, 7, 1.5, "stone", true)
p.disk(town, "Water", 0, 1.53, 0, 6.4, 0.06, "water", false)
p.box(town, "CentralSpill", 0, 2.75, 0, 2, 2.5, 2, "stone", true)
p.box(town, "UpperBasin", 0, 3.85, 0, 4, 0.3, 2.5, "water", true)

local slots = p.add(town, "Folder", "Slots")
for k = 0, 5 do
    local angle = k * math.pi / 3
    local facing = V(math.cos(angle), 0, math.sin(angle))
    local centre = facing * 16
    local slot = p.block(slots, "Slot-" .. k, cf.lookAt(centre + V(0, 0.015, 0), centre + facing + V(0, 0.015, 0)),
        V(3.4, 0.03, 3.4), "ink", false)
    slot:SetAttribute("Slot", k)
    slot:SetAttribute("GroundAnchor", centre)
    p.label(slot, p.face.Top, tostring(k))
end

local start = p.block(town, "ReviewStart", cf.lookAt(V(16, -0.1, 0), V(17, -0.1, 0)),
    V(3, 0.2, 3), "stone", false, "SpawnLocation")
start.Transparency = 1
start.Enabled = true
start.Neutral = true
start.Duration = 0
start.AllowTeamChangeOnTouch = false

for _, x in {-19, 19} do
    for _, z in {-17, 17} do
        local suffix = (if z < 0 then "N" else "S") .. (if x < 0 then "W" else "E")
        local front = -V(x, 0, z).Unit
        local frame = cf.fromMatrix(V(x, 1.5, z), V(front.Z, 0, -front.X), V(0, 1, 0), front)
        p.block(town, "S1-" .. suffix, frame, V(6, 3, 2), "wood", true)
        p.arrow(town,"S1-Front-"..suffix,V(x,3.015,z),front,1.25,"white")
    end
end

local survey = serde.decode("json", fs.readFile("world/six-farm-graybox/placement.json"))
require("./plots")(root, survey)
require("./circulation")(root, town)
require("./landscape")(root, serde.decode("json", fs.readFile("dist/six-farm-graybox-input/forest.json")))

fs.writeFile("dist/six-farm-graybox-input/SixFarmGraybox.rbxm", roblox.serializeModel({root}))
