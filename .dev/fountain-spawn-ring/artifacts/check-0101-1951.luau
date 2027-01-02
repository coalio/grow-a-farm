local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local sha = require("@lune/serde").hash
local source = fs.readFile("tests/fountain-spawn-ring/six-arrivals.edit.luau")

assert(#luau.compile(source) > 0)
local server = assert(source:match("local serverSource = %[%=%[(.-)%]%=%]"))
local client = assert(source:match("local clientSource = %[%=%[(.-)%]%=%]"))
assert(#luau.compile(server) > 0 and #luau.compile(client) > 0)
print("PASS Luau bytecode compilation of Edit installer, server and client")

-- Execute the exact admission predicate on synthetic observations only.
local admission = assert(server:match("^(.-)\nlocal players ="))
local matches = luau.load(admission .. "\nreturn matches")()
local old = {character = {}, root = {}, slot = 1, token = 2}
local new = {character = {}, root = {}, slot = 1, token = 8}
local request = {before = old, epoch = 3, reset = true}
assert(matches(request, 3, "armed", 2, old.character, old.root, old))
assert(not matches(request, 3, "sample", 8, new.character, new.root, new), "accepted unarmed result")
request.armed, request.killed = true, true
assert(matches(request, 3, "sample", 8, new.character, new.root, new))
assert(not matches(nil, 3, "sample", 8, new.character, new.root, new), "accepted missing request")
assert(not matches(request, 2, "sample", 8, new.character, new.root, new), "accepted stale epoch")
assert(not matches(request, 3, "sample", 2, old.character, old.root, old), "accepted old generation")
assert(not matches(request, 3, "sample", 8, {}, new.root, new), "accepted forged character reference")
assert(not matches(request, 3, "sample", 8, new.character, old.root, new), "accepted foreign root")
request.sample = true
assert(not matches(request, 3, "sample", 8, new.character, new.root, new), "accepted repeated sample")
print("PASS synthetic cases against the scenario's actual epoch/token/ref predicate")

for _, item in {
    {"dist/six-farm-graybox.rbxl", 253746, "a6e291cc71490ed7f868752fd1a85db23c88d56b1a39362fb65f93bbe983462a"},
    {"dist/raw/grow-a-farm.rbxl", 108028, "96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258"},
    {"dist/grow-a-farm.rbxl", 108028, "96a34a4b56b7cecfbdeb62501735ccc0703d8bbb1d4e13cd9c0a8abb0d181258"},
} do
    local path, size, digest = table.unpack(item)
    local bytes = fs.readFile(path)
    assert(#bytes == size and sha("sha256", bytes) == digest, path)
    local place = roblox.deserializePlace(bytes)
    for _, instance in place:GetDescendants() do
        assert(not instance.Name:find("COA48Party", 1, true), "scenario mount leaked into " .. path)
        if instance:IsA("LuaSourceContainer") then
            assert(not instance.Source:find("COA48Party", 1, true), "scenario source leaked into " .. path)
        end
    end
    print(("PASS reopened %s (%d bytes, %s), no scenario mounts or script source"):format(path, size, digest))
end
