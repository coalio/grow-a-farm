local Sample = require("./sample")

local render = { subscriptions = 0 }
function render:Connect(callback)
    assert(not self.callback)
    self.subscriptions += 1
    self.callback = callback
    return { Disconnect = function() self.callback = nil end }
end

local engine = { PreRender = render, bindings = 0 }
function engine:BindToRenderStep(_, _, callback)
    assert(not self.witness)
    self.bindings += 1
    self.witness = callback
end
function engine:UnbindFromRenderStep()
    self.witness = nil
end

local now = 0
local function start(frameLimit, markerLimit, duration)
    local capture = Sample.new(function() return now end, frameLimit, markerLimit, duration)
    capture.observe(engine, "test-sample", 0)
    return capture
end
local function emit(dt)
    now += dt
    if render.callback then render.callback(dt) end
    if engine.witness then engine.witness(dt) end
end
local function closed(capture, status)
    assert(capture.result == status, capture.result)
    assert(not render.callback and not engine.witness, "observer leaked after " .. status)
end

local capture = start(8, 8, 5)
for _, dt in { 0.016, 0.2, 0.017 } do emit(dt) end
capture.stop("complete")
closed(capture, "complete")
assert(render.subscriptions == 1 and engine.bindings == 1)
assert(capture.count == 3 and buffer.readf64(capture.raw, 16) == 0.2)
assert(capture.witnesses == 3 and math.abs(buffer.readf32(capture.witnessRaw, 12) - 0.2) < 1e-8)
assert(buffer.readf64(capture.raw, 40) == buffer.readf64(capture.witnessRaw, 28))
print("PASS independent delivery, bounded rows, ordered raw stall and cleanup")

capture = start(1, 2, 1)
emit(0.02)
emit(0.03)
closed(capture, "frame-overflow")
assert(capture.count == 1 and buffer.readf64(capture.raw, 0) == 0.02)

capture = start(1, 2, 1)
emit(0.02)
engine.witness(0.03)
closed(capture, "witness-overflow")
assert(capture.witnesses == 1)

capture = start(4, 1, 1)
capture.run(function()
    capture.mark({ phase = "approach" })
    capture.mark({ phase = "harvest" })
end)
closed(capture, "marker-overflow")
assert(#capture.markers == 1)

capture = start(4, 2, 1)
emit(1.2)
closed(capture, "duration-overflow")

capture = start(4, 2, 1)
capture.run(function()
    emit(0.01)
    error("synthetic move failure")
end)
closed(capture, "error")
assert(capture.detail:find("synthetic move failure", 1, true))

capture = start(4, 2, 1)
local continued = false
capture.run(function()
    emit(0.01)
    capture.stop("cancelled")
    capture.check()
    continued = true
end)
closed(capture, "cancelled")
assert(capture.count == 1 and not capture.detail and not continued)

capture = start(4, 2, 1)
capture.run(function()
    emit(0.01)
    capture.mark({ phase = "approach" })
    emit(0.02)
end)
closed(capture, "complete")
assert(capture.count == 2 and capture.markers[1].row == 1)
local detail = string.rep("x", 599) .. "🙂more"
assert(Sample.detail(detail) == string.rep("x", 599), "truncation must preserve complete UTF-8 characters")
assert(Sample.detail("🙂") == "🙂")
print("PASS stream caps, timeout, marker cap, route error, cancellation and retry")
