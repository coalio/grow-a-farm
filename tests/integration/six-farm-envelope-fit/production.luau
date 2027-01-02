local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local expected = "96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258"
for _, path in {"dist/raw/grow-a-farm.rbxl", "dist/grow-a-farm.rbxl"} do
    local bytes = fs.readFile(path)
    assert(serde.hash("sha256", bytes) == expected, path .. " differs from its pinned wheat bytes")
    local place = roblox.deserializePlace(bytes)
    assert(place.Workspace.Field.Spawn:IsA("SpawnLocation"), path .. " missing wheat place spawn")
    for _, item in place:GetDescendants() do
        assert(not item.Name:lower():match("coa41") and item:GetAttribute("StarterCapOverlaps") == nil
            and item:GetAttribute("GrayboxSha256") == nil and item:GetAttribute("PlacementSha256") == nil
            and not item.Name:match("%-Envelope$")
            and not item.Name:match("^WH%-SeedCover%-") and not item.Name:match("^WH%-Expansion%-"),
            path .. " contains COA-41 overlay volume " .. item:GetFullName())
    end
    print(("PASS COA-41 excluded from %s (%d bytes SHA-256 %s)"):format(path, #bytes, expected))
end
