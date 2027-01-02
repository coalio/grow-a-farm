-- Execute the assembled scripts with two clocks, engine API boundaries and a deterministic scheduler.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local clientBundle, serverBundle, output = unpack(process.args)
local clientSource, serverSource = fs.readFile(clientBundle), fs.readFile(serverBundle)
local runId = "11111111-1111-4111-8111-111111111111"
local receipt = "22222222-2222-4222-8222-222222222222"

local function signal()
    local callbacks = {}
    local event = {}
    function event:Connect(callback)
        callbacks[callback] = true
        return { Disconnect = function() callbacks[callback] = nil end }
    end
    function event:Fire(...)
        for callback in table.clone(callbacks) do callback(...) end
    end
    function event:count()
        local count = 0
        for _ in callbacks do count += 1 end
        return count
    end
    return event
end

local function node(class)
    local attrs = {}
    local object = { Destroying = signal() }
    function object:IsA(name) return name == class end
    function object:SetAttribute(key, value) attrs[key] = value end
    function object:GetAttribute(key) return attrs[key] end
    function object:GetAttributes() return table.clone(attrs) end
    function object:FindFirstChild(key) return self[key] end
    function object:IsDescendantOf() return true end
    if class == "BindableEvent" then object.Event = signal() end
    function object:Destroy()
        self.Destroying:Fire()
        for _, child in table.clone(self) do
            if type(child) == "table" and child.Parent == self then child:Destroy() end
        end
        if self.Event then assert(self.Event:count() == 0, "command connections leaked") end
        if self.Parent then
            self.Parent[self.Name] = nil
            self.Parent = nil
        end
    end
    return setmetatable(object, {
        __newindex = function(self, key, value)
            rawset(self, key, value)
            if key == "Parent" and value and self.Name then value[self.Name] = self end
        end,
    })
end

local function simulate(case)
    local now, runningSide, readyAt = 0, nil, 0
    local active, logs, calls = {}, { client = {}, server = {} }, { client = 0, server = 0 }
    local cancelled, releaseFaults, releaseCalls = 0, 0, 0
    local gapMade, departed, hashFault = false, false, false
    local unexpectedStats = 0
    local storage, scripts, serverScripts, gui = node(), node(), node(), node()
    local player = { FindFirstChildOfClass = function() return gui end }
    local character = {}
    player.Character = character
    gui.Parent = player
    gui:SetAttribute("AssignedFieldId", "Crops")
    gui:SetAttribute("FarmStockV1_wheat", "0,0,0,snapshot")
    local zero = { X = 0, Y = 0, Z = 0 }
    local function rectangle(x, z, size)
        local part = node()
        part.Position, part.Size = { X = x, Y = 0, Z = z }, { X = size, Z = size }
        part:SetAttribute("FieldId", "Crops")
        return part
    end
    local field = node()
    field.Soil, field.Delivery = rectangle(-36, 0, 36), rectangle(-13.5, 9, 7)
    local world = { Farm = { Crops = field }, CurrentCamera = { ViewportSize = "800, 600" } }
    field.Parent = world
    field.Soil.Parent, field.Delivery.Parent = field, field
    local root = rectangle(0, 0, 0)
    local humanoid = { RootPart = root, Health = 100 }
    function character:FindFirstChildOfClass() return humanoid end
    local destination, revision, stored = nil, 0, 0
    function humanoid:MoveTo(target)
        if target == root.Position then
            if case == "release-fault" and releaseFaults == 0 then
                releaseFaults += 1
                error("transient neutral point goal failure")
            end
            destination = nil
        else
            if case == "route-fault" then error("MoveTo failed") end
            destination = target
        end
    end
    function humanoid:Move(vector)
        assert(vector == zero)
        releaseCalls += 1
    end

    local function schedule(side, delay, work)
        local handle = { time = now + delay, side = side, work = work }
        active[handle] = true
        return handle
    end
    local function advance(untilTime, stalled)
        if stalled then now = untilTime end
        while true do
            local nextJob
            for job in active do
                if job.time <= untilTime and (not nextJob or job.time < nextJob.time) then nextJob = job end
            end
            if not nextJob then break end
            active[nextJob] = nil
            now, runningSide = math.max(now, nextJob.time), nextJob.side
            if destination and case ~= "timeout" then
                local target = destination
                local dx, dz = target.X - root.Position.X, target.Z - root.Position.Z
                local distance = math.sqrt(dx * dx + dz * dz)
                if distance <= 2 then
                    root.Position, destination = target, nil
                    if target.X == -36 then
                        revision += 1
                        readyAt = now + 20
                        field.Soil:SetAttribute("Cut0", true)
                        gui:SetAttribute("FarmStockV1_wheat", string.format("%d,3,%d,harvest", revision, stored))
                    elseif target.Z == 9 then
                        revision += 1
                        stored += 3
                        gui:SetAttribute("FarmStockV1_wheat", string.format("%d,0,%d,deposit", revision, stored))
                    end
                else
                    root.Position = { X = root.Position.X + 2 * dx / distance, Y = 0, Z = root.Position.Z + 2 * dz / distance }
                end
            end
            if now >= readyAt then field.Soil:SetAttribute("Cut0", nil) end
            nextJob.work()
        end
        now = untilTime
    end

    local function boot(side, source, parent)
        local client = side == "client"
        local function log(line) table.insert(logs[side], tostring(line)) end
        local script = { Parent = parent, Destroying = signal() }
        local players = { GetPlayers = function()
            if departed then return {} end
            return { player }
        end }
        if client then players.LocalPlayer = player end
        function player:GetNetworkPing()
            assert(runningSide == "client" or runningSide == "server")
            return if runningSide == "client" then 0 else 0.008
        end
        local statsValues = {
            InstanceCount = 800,
            DataSendKbps = 1.5,
            DataReceiveKbps = 0,
        }
        if client then
            statsValues.SceneDrawcallCount = 12
            statsValues.SceneTriangleCount = 1200
        else
            statsValues.HeartbeatTime = 0.001
            statsValues.PhysicsStepTime = 0.002
            statsValues.MovingPrimitivesCount = 4
        end
        local stats = setmetatable({}, {
            __index = function(_, key)
                if key == "GetTotalMemoryUsageMb" then
                    return function()
                        calls[side] += 1
                        return 512 + now / 10
                    end
                end
                if statsValues[key] == nil then
                    unexpectedStats += 1
                    error("unexpected or wrong-side Stats access " .. key)
                end
                if client and key == "SceneDrawcallCount" and case == "gaps" then error("denied") end
                if client and key == "SceneTriangleCount" and case == "gaps" then return 0 / 0 end
                return statsValues[key]
            end,
        })
        local services = {
            Players = players, ReplicatedStorage = storage, Stats = stats,
            RunService = setmetatable({
                IsStudio = function() return case ~= "outside-studio" end,
                IsClient = function() return client end,
                IsServer = function() return not client end,
            }, { __index = function(_, key) error("unexpected frame/scheduler observer " .. key) end }),
            HttpService = {
                GenerateGUID = function() return if client then receipt else runId end,
                JSONEncode = function(_, value) return serde.encode("json", value) end,
            },
            EncodingService = { ComputeStringHash = function(_, payload)
                if client and hashFault and payload:find(" ROW ", 1, true) then error("export disrupted") end
                return serde.hash("sha256", payload)
            end },
        }
        local environment = {
            script = script, workspace = world,
            game = { GetService = function(_, name) return assert(services[name], name) end },
            UserSettings = function()
                return { GetService = function() return { SavedQualityLevel = "QualityLevel01" } end }
            end,
            Instance = { new = node },
            Vector2 = { new = function(x, z) return { Magnitude = math.sqrt(x * x + z * z) } end },
            Vector3 = { zero = zero, new = function(x, y, z) return { X = x, Y = y, Z = z } end },
            Enum = { HashAlgorithm = { Sha256 = "Sha256" } },
            version = function() return "offline-engine-boundary" end,
            os = { clock = function() return now + (if client then 30 else 900) end },
            task = {
                wait = coroutine.yield,
                delay = function(delay, work)
                    if client and case == "gaps" and now > 10 and not gapMade then
                        gapMade = true
                        delay += 3
                    end
                    return schedule(side, delay, work)
                end,
                cancel = function(handle)
                    assert(active[handle], "attempted to cancel a running or stale timer")
                    active[handle] = nil
                    cancelled += 1
                end,
            },
            print = log, warn = log,
        }
        local ok, err = pcall(luau.load(source, { environment = environment }))
        assert(ok == (case ~= "outside-studio"), tostring(err))
        return script
    end

    local function fire(side, session, name, ...)
        local thread = coroutine.create(function(...) session[name].Event:Fire(...) end)
        local function resume(...)
            local ok, delay = coroutine.resume(thread, ...)
            assert(ok, tostring(delay))
            if coroutine.status(thread) ~= "dead" then
                schedule(side, math.max(0.02, delay or 0), resume)
            end
        end
        local args = table.pack(...)
        schedule(side, 0, function() resume(table.unpack(args, 1, args.n)) end)
        advance(now)
    end

    local serverScript = boot("server", serverSource, serverScripts)
    local clientScript = boot("client", clientSource, scripts)
    local server, client = serverScripts.OneFieldResourceSession, scripts.OneFieldResourceSession
    if case == "outside-studio" then
        assert(not server and not client and not next(active))
        return
    end
    assert(server and client, "resource sessions must appear on both sides")
    fire("client", client, "Start")
    assert(client:GetAttribute("State") == "ready", "a missing server must leave the local route untouched")
    fire("server", server, "Start")
    local gate = assert(storage.OneFieldResourceGate)
    assert(gate:GetAttribute("RunId") == runId)
    fire("server", server, "Start")
    assert(storage.OneFieldResourceGate == gate)
    advance(2)
    if case ~= "missing-client" then
        fire("client", client, "Start")
        fire("client", client, "Start")
        if client:GetAttribute("State") == "running" then
            local before = #logs.client
            fire("client", client, "Export")
            assert(#logs.client == before, "active export wrote data")
        end
    end
    advance(2.4)
    if case == "cancelled" or case == "release-fault" then
        assert(destination, "expected a mid-leg pending move")
        fire("client", client, "Abort")
    elseif case == "destroyed" then
        assert(destination)
        clientScript.Destroying:Fire()
    elseif case == "server-abort" then
        fire("server", server, "Abort")
    elseif case == "departure" then
        departed = true
    end
    advance(4)
    if case == "cancelled" or case == "release-fault" or case == "destroyed" or case == "server-abort" then
        assert(not destination and releaseCalls > 0, "movement remained queued")
    end
    if case == "gaps" or case == "complete" or case == "export-fault" then
        fire("server", server, "Finish", "not-a-receipt")
        assert(server:GetAttribute("State") == "running")
    end
    if case == "late-schedule" then advance(103, true) end
    advance(if case == "missing-client" then 141 else math.max(now, 85))
    if case ~= "missing-client" and case ~= "destroyed" then
        local expected = ({
            cancelled = "cancelled", ["server-abort"] = "fault", ["route-fault"] = "fault",
            timeout = "fault", ["late-schedule"] = "timeout", ["release-fault"] = "fault", departure = "fault",
        })[case] or "complete"
        assert(client:GetAttribute("State") == expected, case .. ": unexpected client state")
        if server:GetAttribute("State") == "running" then
            fire("server", server, "Finish", client:GetAttribute("Receipt"))
        end
        if case == "export-fault" then hashFault = true end
        fire("client", client, "Export")
        advance(now + 1)
        if case == "export-fault" then
            assert(client:GetAttribute("ExportState") == "error")
            fs.writeFile(output .. "/export-fault.client.log", table.concat(logs.client, "\n") .. "\n")
            table.clear(logs.client)
            hashFault = false
            fire("client", client, "Export")
            advance(now + 1)
            assert(client:GetAttribute("ExportState") == "complete")
        else
            assert(client:GetAttribute("ExportState") == "complete")
        end
        fire("client", client, "Discard")
    elseif case == "missing-client" then
        assert(server:GetAttribute("State") == "timeout")
        fire("client", client, "Discard")
    elseif case == "destroyed" then
        fire("server", server, "Abort")
    end
    assert(not storage.OneFieldResourceGate, "the server run gate leaked")
    if case == "departure" then assert(server:GetAttribute("State") == "fault") end
    if case == "server-abort" then assert(server:GetAttribute("State") == "cancelled") end
    fire("server", server, "Export")
    advance(now + 1)
    assert(server:GetAttribute("ExportState") == "complete")
    fire("server", server, "Discard")
    assert(not scripts.OneFieldResourceSession and not serverScripts.OneFieldResourceSession)
    assert(not next(active), "a timer or route coroutine leaked")
    assert(unexpectedStats == 0, "attempted an undocumented or wrong-side Stats read")
    assert(clientScript.Destroying:count() == 0 and serverScript.Destroying:count() == 0)
    if case == "complete" or case == "gaps" then
        assert(calls.client >= 40 and calls.client <= 65 and calls.server <= 86 and cancelled >= 1)
        assert(revision >= 4 and stored >= 6, "actual assembled route did not complete two laps")
    end
    for side, lines in logs do
        local payload = table.concat(lines, "\n") .. "\n"
        if case == "export-fault" then
            fs.writeFile(output .. "/export-retry." .. side .. ".log", payload)
        end
        if case ~= "export-fault" or side == "server" then
            fs.writeFile(output .. "/" .. case .. "." .. side .. ".log", payload)
        end
    end
end

for _, case in {
    "complete", "gaps", "cancelled", "missing-client", "route-fault", "timeout", "release-fault",
    "export-fault", "destroyed", "server-abort", "departure", "late-schedule", "outside-studio",
} do
    simulate(case)
end
print("PASS generated client/server bundles, real driver, permissions, cancellation, faults and unload")
