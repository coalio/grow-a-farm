local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Export = require("./export")

local profile, output = process.args[1], assert(process.args[2])
local capacity = if profile == "short" then 24000 else 288000
local markers = table.create(1024)
local render, witness = buffer.create(capacity * 16), buffer.create(capacity * 12)
local tiny = 2 ^ -1074
for i = 1, capacity do
    local r, w = (i - 1) * 16, (i - 1) * 12
    buffer.writef64(render, r, tiny)
    buffer.writef64(render, r + 8, tiny * i)
    buffer.writef32(witness, w, 2 ^ -149)
    buffer.writef64(witness, w + 4, tiny * i)
end
for i = 1, 1024 do
    markers[i] = {
        lap = 9007199254740991, row = capacity, elapsed = 1199.9999999999998,
        phase = "harvest_settle", window = "measured", cut = 144,
        x = -17.539499282836914, z = -1.1111111111111112e-123,
        stock = { revision = 9007199254740991, carried = 9007199254740991, stored = 9007199254740991,
            action = "snapshot" },
    }
end
local status = {
    raw = render, witnessRaw = witness, count = capacity, witnesses = capacity, markers = markers,
    result = "frame-overflow", stoppedAt = 100,
    detail = string.rep("\0\1\n\\\"🙂", 60),
    disconnect = function() return true end,
}
local metadata = {
    id = string.rep("x", 64), profile = profile, source = "synthetic", observer = true,
    engineVersion = string.rep("\1", 128), viewport = string.rep("界", 128),
    graphicsSetting = string.rep("\0", 128),
    placeSha256 = string.rep("a", 64), sourceSha256 = string.rep("b", 64),
}
local lines = {}
Export.write(status, metadata, function(value) return serde.encode("json", value) end,
    function(payload) return serde.hash("sha256", payload) end,
    function(line) table.insert(lines, line) end)
fs.writeFile(output, table.concat(lines, "\n") .. "\n")
