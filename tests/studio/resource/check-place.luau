local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local process = require("@lune/process")

local placePath, mapPath = unpack(process.args)
local place = roblox.deserializePlace(fs.readFile(placePath))
local markers = {
    "OneFieldResourceSession", "OneFieldResourceGate", "OneFieldResourceClient", "OneFieldResourceServer",
    "FARMSTATS1", "one-field-short-resource",
}
for _, instance in place:GetDescendants() do
    for _, marker in markers do
        assert(instance.Name ~= marker, "resource control present in production place")
        if instance:IsA("LuaSourceContainer") then
            assert(not instance.Source:find(marker, 1, true), "resource source present in production place")
        end
    end
end

local mapped = 0
local function check(node)
    for _, path in node.filePaths or {} do
        local normalized = "/" .. path:gsub("\\", "/")
        assert(not normalized:find("/tests/", 1, true) and not normalized:find("/stats-0101-0606/", 1, true),
            "test path in production source map: " .. path)
        mapped += 1
    end
    for _, child in node.children or {} do check(child) end
end
check(serde.decode("json", fs.readFile(mapPath)))
assert(mapped > 0, "expected mapped production paths")
print(string.format("PASS serialized place resource exclusion and %d production path mappings", mapped))
