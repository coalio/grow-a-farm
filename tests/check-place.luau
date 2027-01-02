-- Check the actual serialized production artifact, including npm package mounts.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("dist/grow-a-farm.rbxl"))
local packages = place.ReplicatedStorage.rbxts_include.node_modules
local flamework = packages["@flamework"]
assert(flamework.core.out:IsA("ModuleScript") and flamework.components.out:IsA("ModuleScript"))
assert(place.ServerScriptService.TS.main:IsA("Script"))
assert(place.StarterPlayer.StarterPlayerScripts.TS.main:IsA("LocalScript"))
assert(place.ReplicatedFirst.TS.join:IsA("LocalScript"))
for _, instance in place:GetDescendants() do
    local name = instance.Name:lower()
    assert(name ~= "lunit" and name ~= "tests" and name ~= "originallayout"
        and name ~= "onefieldbaseline" and name ~= "onefieldbaselinesession"
        and not name:match("^farmtest")
        and not name:match("%.test$") and not name:match("%.spec$"),
        "Test dependency or fixture leaked into place at " .. instance:GetFullName())
    if instance:IsA("LuaSourceContainer") then
        assert(not instance.Source:find("FARMBENCH1", 1, true)
            and not instance.Source:find("FARMBENCH2", 1, true)
            and not instance.Source:find("FARMBENCH3", 1, true)
            and not instance.Source:find("OneFieldBaselineSession", 1, true),
            "One-field test instrumentation leaked into place at " .. instance:GetFullName())
    end
end
print("PASS production entry points, Flamework and test isolation")
