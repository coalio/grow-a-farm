-- Exact artifact pins and explicit runtime-mount exclusion.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local wheat = "96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258"
local graybox = "2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43"

for _, item in {
    {"dist/raw/grow-a-farm.rbxl", wheat},
    {"dist/grow-a-farm.rbxl", wheat},
    {"dist/six-farm-graybox.rbxl", graybox},
} do
    local path, expected = table.unpack(item)
    local bytes = fs.readFile(path)
    assert(serde.hash("sha256", bytes) == expected, "unexpected place bytes: " .. path)
    local place = roblox.deserializePlace(bytes)
    local scriptCount = 0
    for _, instance in place:GetDescendants() do
        local name = instance:GetFullName():lower()
        assert(not name:find("coa53", 1, true) and not name:find("graybox-route-sweeps", 1, true)
            and not name:find("coasweeptest", 1, true) and not name:find(".tests.", 1, true),
            "sweep content mounted: " .. name)
        if instance:IsA("LuaSourceContainer") then
            scriptCount += 1
            assert(not instance.Source:lower():find("coa53", 1, true), "sweep source mounted: " .. name)
        end
    end
    assert((scriptCount == 0) == (expected == graybox), "unexpected runtime script count")
    print(("PASS %s sha256 %s; %d Lua source containers"):format(path, expected, scriptCount))
end
