local Capture = {}
local period = 1

local function nonnegative(n)
    return type(n) == "number" and n >= 0 and n < math.huge
end

local function measure(read, count)
    local ok, value = pcall(read)
    if not ok then return "read-error" end
    if not nonnegative(value) or (count and (value % 1 ~= 0 or value > 9007199254740991)) then
        return "unavailable"
    end
    return value
end

function Capture.reader(stats, player, client)
    local function memory() return stats:GetTotalMemoryUsageMb() end
    local function instances() return stats.InstanceCount end
    local function send() return stats.DataSendKbps end
    local function receive() return stats.DataReceiveKbps end
    local function ping() return player:GetNetworkPing() end
    local function draws() return stats.SceneDrawcallCount end
    local function triangles() return stats.SceneTriangleCount end
    local function scheduler() return stats.HeartbeatTime end
    local function physics() return stats.PhysicsStepTime end
    local function moving() return stats.MovingPrimitivesCount end
    return function(row)
        row[3] = measure(memory)
        row[4] = measure(instances, true)
        row[5] = measure(send)
        row[6] = measure(receive)
        row[7] = measure(ping)
        row[8] = if client then measure(draws, true) else "wrong-side"
        row[9] = if client then measure(triangles, true) else "wrong-side"
        row[10] = if client then "wrong-side" else measure(scheduler)
        row[11] = if client then "wrong-side" else measure(physics)
        row[12] = if client then "wrong-side" else measure(moving, true)
    end
end

function Capture.new(limit, validate, onStop)
    local first = os.clock()
    local capture = { status = "running", rows = table.create(limit), marks = table.create(64) }
    local pending
    function capture.elapsed() return os.clock() - first end

    function capture.stop(status)
        if capture.status ~= "running" then return end
        capture.stopped = capture.elapsed()
        capture.status = if status == "complete" and capture.stopped >= limit then "timeout" else status
        if pending then
            local timer = pending
            pending = nil
            if not pcall(task.cancel, timer) then capture.status = "fault" end
        end
        onStop()
    end

    function capture.check()
        if capture.status == "running" and capture.elapsed() >= limit then capture.stop("timeout") end
        assert(capture.status == "running", "resource capture ended")
        validate()
    end

    function capture.mark(marker)
        capture.check()
        if #capture.marks == 64 then
            capture.stop("overflow")
            error("resource phase marker capacity reached")
        end
        table.insert(capture.marks, { marker.lap, marker.phase, capture.elapsed() })
    end

    function capture.start(read)
        local function tick()
            pending = nil
            if capture.status ~= "running" then return end
            local ok = pcall(function()
                capture.check()
                if #capture.rows == limit then
                    capture.stop("overflow")
                    return
                end
                local row = table.create(12)
                row[1] = capture.elapsed()
                read(row)
                row[2] = capture.elapsed()
                assert(nonnegative(row[1]) and nonnegative(row[2]) and row[2] >= row[1]
                    and (#capture.rows == 0 or row[1] >= capture.rows[#capture.rows][2]), "sample clock regressed")
                if row[2] >= limit then
                    capture.stop("timeout")
                    return
                end
                table.insert(capture.rows, row)
                pending = task.delay(period, tick)
            end)
            if not ok then capture.stop("fault") end
        end
        tick()
    end
    return capture
end

return Capture
