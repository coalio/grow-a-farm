-- Run once in the Client Command Bar of a fresh disposable short ON Play.
local player = game:GetService("Players").LocalPlayer
local heartbeat = game:GetService("RunService").Heartbeat
local http = game:GetService("HttpService")
local session = assert(player.PlayerScripts:FindFirstChild("OneFieldBaselineSession"))
assert(session:GetAttribute("State") == "ready", "fresh Play required")
local humanoid = assert(player.Character:FindFirstChildOfClass("Humanoid"))
local root = assert(humanoid.RootPart)
local trace = {}
local function record(tag, sample)
    sample.tag = tag
    table.insert(trace, sample)
    return sample
end
local function xyz(vector) return { vector.X, vector.Y, vector.Z } end
local function snapshot()
    return {
        clock = os.clock(),
        position = xyz(root.Position),
        velocity = xyz(root.AssemblyLinearVelocity),
        target = xyz(humanoid.WalkToPoint),
        direction = xyz(humanoid.MoveDirection),
        state = session:GetAttribute("State"),
    }
end
local function horizontal(a, b)
    return math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2)
end
local gate, zero = { -18, 0, 0 }, { 0, 0, 0 }
local function midLeg(sample)
    local x = sample.position[1]
    return horizontal(sample.target, gate) <= 0.25 and math.abs(sample.position[3]) <= 0.5
        and x >= -10 and x <= -3 and sample.velocity[1] <= -4
end

local ok, failure = pcall(function()
    local start = record("start-dispatch", snapshot())
    session.Start:Fire()
    local previous = start
    local dispatch
    for _ = 1, 640 do
        heartbeat:Wait()
        local current = snapshot()
        assert(current.clock - start.clock <= 2.5, "missed moving first leg")
        assert(current.state == "running", "capture stopped before mid-leg abort")
        if midLeg(current) then
            record("before-dispatch", previous)
            dispatch = record("abort-dispatch", current)
            session.Abort:Fire(true)
            break
        end
        previous = current
    end
    assert(dispatch, "no dispatch sample")
    assert(dispatch.clock - previous.clock <= 0.075, "insufficient pre-dispatch resolution")

    local follow = {}
    while #follow < 640 do
        heartbeat:Wait()
        local sample = record("heartbeat", snapshot())
        table.insert(follow, sample)
        if sample.clock - dispatch.clock >= 1.4 then break end
    end
    -- Read the handler's synchronous snapshots after observing motion, even if
    -- the BindableEvent callback was deferred relative to its Fire call.
    local observation = http:JSONDecode(assert(session:GetAttribute("AbortObservation"), "no abort handler evidence"))
    local at = record("abort-handler-before-stop", assert(observation.before))
    local immediate = record("abort-handler-after-stop", assert(observation.after))
    assert(observation.status == "cancelled" and session:GetAttribute("State") == "cancelled", "missing cancelled status")
    assert(midLeg(at), "handler hit prior arrival, different route target or nonmoving avatar")
    assert(at.clock >= dispatch.clock and at.clock - dispatch.clock <= 0.075, "abort dispatch latency exceeds proof budget")
    assert(immediate.clock >= at.clock and immediate.clock - at.clock <= 0.025, "missing immediate resolution")
    assert(horizontal(at.position, immediate.position) <= 0.25
        and horizontal(immediate.target, immediate.position) <= 0.25, "point goal was not promptly neutralized")

    local lastClock = immediate.clock
    local settledPosition
    for _, sample in follow do
        if sample.clock <= immediate.clock then continue end
        local elapsed = sample.clock - immediate.clock
        assert(sample.clock - lastClock <= 0.075, "gap in post-abort observation")
        assert(horizontal(sample.target, immediate.target) <= 0.25, "point target changed after abort")
        assert(horizontal(sample.position, immediate.position) <= 2, "continued approach or another leg")
        if elapsed >= 0.25 then
            settledPosition = settledPosition or sample.position
            assert(horizontal(sample.velocity, zero) <= 0.75 and horizontal(sample.direction, zero) <= 0.05
                and horizontal(sample.position, settledPosition) <= 0.3, "motion persisted or resumed")
        end
        lastClock = sample.clock
    end
    assert(settledPosition and lastClock - immediate.clock >= 1.25, "insufficient subsequent updates")
end)
if not ok and session:GetAttribute("State") == "running" then session.Abort:Fire() end
table.sort(trace, function(a, b) return a.clock < b.clock end)
local id = tostring(session:GetAttribute("RunId"))
for index, sample in trace do
    print("BaselineAbortProbe " .. id .. " " .. index .. " " .. http:JSONEncode(sample))
    if index % 16 == 0 then task.wait() end
end
assert(ok, failure)
print("BaselineAbortProbe " .. id .. " passed; export and verify cancelled status separately")
