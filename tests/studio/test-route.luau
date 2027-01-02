local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Sample = require("./sample")
local Route = require("./route")
local Export = require("./export")

local profile = process.args[1] or "short"
local observer = process.args[3] ~= "off"
local seconds = 0
local tick = 0
local loss = process.args[4]
local render = {}
function render:Connect(callback)
    assert(not self.callback)
    self.callback = callback
    return { Disconnect = function() self.callback = nil end }
end

local engine = { PreRender = render }
function engine:BindToRenderStep(_, _, callback)
    assert(not self.witness)
    self.witness = callback
end
function engine:UnbindFromRenderStep()
    self.witness = nil
end

local capture = Sample.new(function() return seconds end, 288000, 1024, 1200)
if observer then capture.observe(engine, "synthetic", 0) end
local placeHash = string.rep("a", 64)
local metadata = {
    id = "synthetic-" .. profile,
    profile = profile,
    source = "synthetic",
    observer = observer,
    engineVersion = "synthetic",
    viewport = "synthetic",
    graphicsSetting = "synthetic",
    placeSha256 = placeHash,
    sourceSha256 = string.rep("b", 64),
}

local stalled = false
local spike = tonumber(fs.readFile("tests/studio/long-interval-seconds.txt"))
local function advance(duration)
    local untilTime = seconds + duration
    while seconds < untilTime do
        local dt = 1 / 60
        if not stalled and seconds > (if profile == "sustained" then 1040 else 40) then
            dt = spike
            stalled = true
        end
        local frameEnd = seconds + dt
        if loss == "common-coalesced" and dt == spike then
            -- Insert a hidden tick with neither delivery. The same public
            -- deltas and callback times describe a stall or shared loss.
            seconds += dt / 2
            tick += 1
        end
        seconds = frameEnd
        tick += 1
        local dropped = (loss == "early" and tick == 1) or (loss == "inside" and tick == 30)
            or (loss == "witness" and tick == 30) or (loss == "common" and tick == 30)
        if render.callback and (not dropped or loss == "witness") then render.callback(dt) end
        if engine.witness and (not dropped or loss == "inside" or loss == "early") then engine.witness(dt) end
    end
end

local revision, carry, stored, cutUntil = 0, 0, 0, 0
local currentX, currentZ = 0, 0
local action = "snapshot"
local function stock()
    return { revision = revision, carried = carry, stored = stored, action = action }
end
local function walk(x, z)
    assert((z == 0 and (x == 0 or x == -18 or x == -36 or x == -13.5))
        or (z == 9 and x == -13.5))
    advance(0.65)
    currentX, currentZ = x, z
    if x == -36 then
        assert(carry == 0 and seconds >= cutUntil)
        cutUntil = seconds + 20
        revision += 3
        carry = 27
        action = "harvest"
    elseif z == 9 then
        assert(carry == 27)
        revision += 1
        stored += carry
        carry = 0
        action = "deposit"
    end
end
advance(0.05)
capture.run(function()
    Route.run(capture, profile, {
        walk = walk,
        wait = advance,
        stock = stock,
        position = function() return currentX, currentZ end,
        cutCount = function() return if seconds < cutUntil then 27 else 0 end,
    })
    if loss == "late" then
        tick += 1
        seconds += 1 / 60
        engine.witness(1 / 60)
    end
end)
assert(capture.result == "complete", capture.detail)
assert(not render.callback and not engine.witness and stalled and carry == 0 and stored >= 54)
assert(capture.markers[1].phase == "approach" and capture.markers[#capture.markers].phase == "lap_end")
local lines = {}
Export.write(capture, metadata, function(value) return serde.encode("json", value) end,
    function(payload) return serde.hash("sha256", payload) end,
    function(line) table.insert(lines, line) end)
assert((if observer then #lines > 120 else #lines == #capture.markers + 2)
    and lines[1]:find(" HEAD ", 1, true) and lines[#lines]:find(" END ", 1, true))
fs.writeFile(assert(process.args[2], "give an ignored export path"), table.concat(lines, "\n") .. "\n")
print("PASS synthetic " .. profile .. " route/lifecycle/export: " .. capture.count
    .. " render rows, " .. capture.witnesses .. " witness rows, " .. #capture.markers .. " anchors")
