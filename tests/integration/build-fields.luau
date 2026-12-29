-- Produce a disposable Studio fixture. Wrap only the map definition in this copy.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("dist/grow-a-farm.rbxl"))
local definitions = place.ReplicatedStorage.TS.definitions
definitions.layout.Name = "originalLayout"
local layout = roblox.Instance.new("ModuleScript")
layout.Name = "layout"
layout.Source = [[
local fields = table.clone(require(script.Parent.originalLayout).fields)
table.insert(fields, {
    id = "North", crop = "wheat",
    x = -21, z = 25, columns = 5, rows = 3, spacing = 3,
    gateWidth = 6, pathLength = 12,
    storage = { x = -10, z = 32, size = 6 },
})
return { fields = fields }
]]
layout.Parent = definitions
fs.writeFile("dist/farm-multi.rbxl", roblox.serializePlace(place))
