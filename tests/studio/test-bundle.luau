-- Execute the exact generated LocalScript with an ordinary-client engine boundary.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local function signal()
    local callbacks = {}
    local event = { subscriptions = 0 }
    function event:Connect(callback)
        self.subscriptions += 1
        callbacks[callback] = true
        return { Disconnect = function() callbacks[callback] = nil end }
    end
    function event:Once(callback)
        local connection
        connection = self:Connect(function(...)
            connection:Disconnect()
            callback(...)
        end)
        return connection
    end
    function event:fire(...)
        for callback in callbacks do callback(...) end
    end
    function event:queued()
        return next(callbacks)
    end
    function event:active()
        local count = 0
        for _ in callbacks do count += 1 end
        return count
    end
    return event
end

local function node(attributes)
    local object = {}
    local attrs = attributes or {}
    function object:SetAttribute(key, value) attrs[key] = value end
    function object:GetAttribute(key) return attrs[key] end
    function object:GetAttributes() return table.clone(attrs) end
    function object:FindFirstChild(key) return self[key] end
    function object:IsDescendantOf() return true end
    function object:Destroy()
        if self.Parent then self.Parent[self.Name] = nil end
    end
    return setmetatable(object, {
        __newindex = function(self, key, value)
            rawset(self, key, value)
            if key == "Parent" and self.Name then value[self.Name] = self end
        end,
    })
end

local function rectangle(x, z, size)
    local part = node({ FieldId = "Crops" })
    part.Position = { X = x, Y = 0, Z = z }
    part.Size = { X = size, Z = size }
    return part
end

local function boot(source, id, fault)
    local engine = { moves = 0, releases = 0, binds = 0, now = 0 }
    local pendingMove, vectorIntent
    local pendingMotion = fault == "pending-motion" or fault == "moving-callback" or fault == "moving-release"
        or fault == "moving-target-fault"
    local zero = { X = 0, Y = 0, Z = 0 }
    local runService = {
        IsStudio = function() return true end,
        IsClient = function() return true end,
        BindToRenderStep = function(_, name, priority, callback)
            assert(not engine.bound and priority == 0)
            engine.binds += 1
            engine.bound, engine.witness = name, callback
            if fault == "partial" then error("binding failed after registration") end
        end,
        UnbindFromRenderStep = function(_, name)
            assert(name == engine.bound)
            if fault == "unbind" and not engine.retriedUnbind then
                engine.retriedUnbind = true
                error("transient unbind fault")
            end
            engine.bound, engine.witness = nil, nil
        end,
    }
    local render = signal()
    setmetatable(runService, {
        __index = function(_, key)
            if key == "FrameNumber" then
                error("The current thread cannot read 'FrameNumber' (lacking capability InternalTest)", 2)
            end
            if key == "PreRender" then
                assert(fault ~= "denied-render" and fault ~= "off", "PreRender unavailable")
                return render
            end
            error("unexpected RunService member " .. key, 2)
        end,
    })
    local field = { Soil = rectangle(-36, 0, 36), Delivery = rectangle(-13.5, 9, 7) }
    local world = { Farm = { Crops = field }, CurrentCamera = { ViewportSize = "800, 600" } }
    local gui = node({ AssignedFieldId = "Crops", FarmStockV1_wheat = "0,0,0,snapshot" })
    local character = {}
    local humanoid = { RootPart = rectangle(0, 0, 0), Health = 100, WalkToPoint = zero, MoveDirection = zero }
    humanoid.RootPart.AssemblyLinearVelocity = zero
    function character:FindFirstChildOfClass(class) if class == "Humanoid" then return humanoid end end
    function humanoid:MoveTo(position)
        local current = self.RootPart.Position
        if position.X == current.X and position.Z == current.Z then
            if fault == "moving-target-fault" and not engine.retriedTarget then
                engine.retriedTarget = true
                error("transient neutral goal fault")
            end
            self.WalkToPoint = position
            pendingMove = nil
            return
        end
        self.WalkToPoint = position
        engine.moves += 1
        pendingMove = position
        if fault == "walk" then error("MoveTo failed") end
    end
    function humanoid:Move(direction)
        assert(direction == zero)
        engine.releases += 1
        if (fault == "late-release" or fault == "moving-release") and engine.releases == 1 then
            error("late movement release fault")
        end
        self.MoveDirection = direction
        vectorIntent = direction
    end
    local player = { Character = character, PlayerScripts = node(), FindFirstChildOfClass = function() return gui end }
    gui.Parent = player
    field.Soil.Parent, field.Delivery.Parent = field, field
    field.Parent = world
    function field:IsDescendantOf() return true end
    local messages = {}
    local function log(line) table.insert(messages, tostring(line)) end
    local services = {
        RunService = runService,
        Players = { LocalPlayer = player, GetPlayers = function() return { player } end },
        HttpService = {
            GenerateGUID = function() return id end,
            JSONEncode = function(_, value) return serde.encode("json", value) end,
        },
        EncodingService = { ComputeStringHash = function(_, payload)
            if engine.failExport and payload:find(" 2 ", 1, true) then error("injected export fault") end
            return serde.hash("sha256", payload)
        end },
    }
    local script = { Parent = player.PlayerScripts, Destroying = signal() }
    local revision, carried, stored, readyAt = 0, 0, 0, 0
    local function advance(seconds)
        local deadline = engine.now + (seconds or 0.01)
        repeat
            local dt = 1 / 60
            engine.now += dt
            if not pendingMove then
                humanoid.RootPart.AssemblyLinearVelocity = zero
            elseif pendingMotion and math.abs(pendingMove.X - humanoid.RootPart.Position.X) > 0.25 then
                local current = humanoid.RootPart.Position
                humanoid.RootPart.Position = { X = current.X - 0.25, Y = current.Y, Z = current.Z }
                humanoid.RootPart.AssemblyLinearVelocity = { X = -15, Y = 0, Z = 0 }
                humanoid.MoveDirection = { X = -1, Y = 0, Z = 0 }
            else
                local pos = pendingMove
                pendingMove = nil
                humanoid.RootPart.Position = pos
                if pos.X == -36 then
                    revision += 3
                    carried = 27
                    readyAt = engine.now + 20
                    field.Soil:SetAttribute("Cut0", true)
                    gui:SetAttribute("FarmStockV1_wheat", string.format("%d,%d,%d,harvest", revision, carried, stored))
                elseif pos.Z == 9 then
                    revision += 1
                    stored += carried
                    carried = 0
                    gui:SetAttribute("FarmStockV1_wheat", string.format("%d,0,%d,deposit", revision, stored))
                end
            end
            if engine.now >= readyAt then field.Soil:SetAttribute("Cut0", nil) end
            if fault ~= "no-events" then
                render:fire(if fault == "render-callback" and engine.moves > 0 then nil else dt)
                if engine.witness then
                    engine.witness(if fault == "witness-callback" and engine.moves > 0 then nil else dt)
                end
            end
        until engine.now >= deadline
    end
    local settings = setmetatable({}, { __index = function(_, key)
        assert(key == "SavedQualityLevel")
        assert(fault ~= "denied-quality", "SavedQualityLevel unavailable")
        return "QualityLevel01"
    end })
    luau.load(source, {
        debugName = "OneFieldBaseline",
        environment = {
            game = { GetService = function(_, name) return assert(services[name], name) end },
            workspace = world,
            script = script,
            UserSettings = function() return { GetService = function() return settings end } end,
            version = function() return "offline-engine-boundary" end,
            Enum = { HashAlgorithm = { Sha256 = "Sha256" }, RenderPriority = { First = { Value = 0 } } },
            Instance = { new = function(class)
                local instance = node()
                if class == "BindableEvent" then
                    instance.Event = signal()
                    function instance:Fire(...) self.Event:fire(...) end
                end
                return instance
            end },
            Vector2 = { new = function(x, z) return { Magnitude = math.sqrt(x * x + z * z) } end },
            Vector3 = { zero = zero, new = function(x, y, z) return { X = x, Y = y, Z = z } end },
            task = { wait = coroutine.yield },
            print = log,
            warn = log,
            os = { clock = function() return engine.now end },
        },
    })()
    local session = assert(player.PlayerScripts:FindFirstChild("OneFieldBaselineSession"))
    local function resume(thread)
        local ok, delay = coroutine.resume(thread)
        assert(ok, delay)
        return delay
    end
    function engine.start()
        local thread = coroutine.create(function() session.Start:Fire() end)
        return thread, resume(thread)
    end
    function engine.drain(thread, delay, atYield)
        local waits = 0
        while coroutine.status(thread) ~= "dead" do
            waits += 1
            assert(waits < 20000, "client control did not finish")
            if atYield then atYield() end
            advance(delay)
            delay = resume(thread)
        end
    end
    function engine.export()
        local first = #messages + 1
        local thread = coroutine.create(function() session.Export:Fire() end)
        engine.drain(thread, resume(thread))
        local records = {}
        for i = first, #messages do
            if messages[i]:find("^FARMBENCH%d+ ") then table.insert(records, messages[i]) end
        end
        return records
    end
    function engine.detached()
        return render:active() == 0 and not engine.bound
    end
    function engine.present()
        return player.PlayerScripts:FindFirstChild("OneFieldBaselineSession") == session
    end
    function engine.discard()
        session.Discard:Fire()
        assert(not engine.present() and script.Destroying:active() == 0)
    end
    engine.motion = function()
        return humanoid.RootPart.Position.X, pendingMove and pendingMove.X, vectorIntent == zero
    end
    engine.advance = advance
    engine.destroy = function() script.Destroying:fire() end
    engine.render = render
    engine.messages = messages
    return session, engine
end

local function exported(session, records, status, detail)
    assert(session:GetAttribute("State") == status, tostring(session:GetAttribute("Detail")))
    assert(session:GetAttribute("ExportState") == "complete")
    assert(records[1] and records[#records]:find(" END ", 1, true), "expected explicit finished export")
    local metadata = { assert(records[1]:match(" HEAD (.+)$")) }
    for index = 2, #records do
        local part = records[index]:match(" META (.+)$")
        if not part then break end
        table.insert(metadata, part)
    end
    local head = serde.decode("json", table.concat(metadata))
    assert(head.status == status and head.id == session:GetAttribute("RunId"))
    if detail then assert(head.detail and head.detail:find(detail, 1, true), head.detail) end
    return head
end

local source = fs.readFile(assert(process.args[1], "pass a generated LocalScript"))
local mode = process.args[2] or "on"
local failurePath = process.args[3]
local function save(records, suffix)
    if failurePath then fs.writeFile(failurePath .. "-" .. suffix .. ".log", table.concat(records, "\n") .. "\n") end
end

if mode == "motion" then
    for _, stop in { "abort", "callback", "release-fault", "target-fault", "destroy" } do
        local fault = if stop == "callback" then "moving-callback"
            elseif stop == "release-fault" then "moving-release"
            elseif stop == "target-fault" then "moving-target-fault" else "pending-motion"
        local session, engine = boot(source, "pending-" .. stop, fault)
        local thread, delay = engine.start()
        local abortedAt
        engine.drain(thread, delay, function()
            if abortedAt or engine.moves == 0 then return end
            engine.advance(0.15)
            local before, goal = engine.motion()
            assert(before < -1 and before > -12 and goal == -18, "stop must hit a moving first leg")
            local queuedRender, queuedWitness = engine.render:queued(), engine.witness
            if stop == "callback" then queuedRender(nil)
            elseif stop == "destroy" then engine.destroy()
            else session.Abort:Fire(true) end
            local after, remaining, zeroIntent = engine.motion()
            assert(engine.detached(), "stop must disconnect both observers immediately")
            assert(after == before and remaining == nil and zeroIntent, "stop left the pending MoveTo intent active")
            queuedRender(1 / 60)
            queuedWitness(1 / 60)
            abortedAt = after
            if stop == "target-fault" then
                assert(engine.releases == 2, "first neutral goal fault suppressed the independent zero input")
            end
            if stop ~= "callback" and stop ~= "destroy" then
                local proof = serde.decode("json", session:GetAttribute("AbortObservation"))
                assert(proof.before.target[1] == -18 and proof.before.velocity[1] == -15)
                assert(proof.before.position[1] == before and proof.after.position[1] == before)
                assert(proof.after.target[1] == before and proof.after.direction[1] == 0)
            end
        end)
        assert(abortedAt and engine.moves == 1)
        engine.advance(1.25)
        assert(engine.motion() == abortedAt and engine.moves == 1, "route resumed after stop")
        if stop == "destroy" then
            assert(not engine.present())
        else
            local records = engine.export()
            local status = if stop == "callback" then "callback-error" elseif stop == "abort" then "cancelled" else "error"
            local head = exported(session, records, status)
            assert(head.markers == 1 and head.renders == head.witnesses and head.renders > 1)
            save(records, stop)
            engine.discard()
        end
    end
    print("PASS pending motion neutralized at Abort, callback failure, transient release fault and destruction")
    return
end

if mode == "off" then
    local session, engine = boot(source, "bundle-off", "off")
    engine.drain(engine.start())
    local records = engine.export()
    local head = exported(session, records, "complete")
    assert(not head.observer and head.renders == 0 and head.witnesses == 0 and head.markers >= 22)
    assert(engine.render.subscriptions == 0 and engine.binds == 0 and engine.moves > 0 and engine.releases == 1)
    save(records, "off")
    engine.discard()
    print("PASS ordinary bundle OFF has no observer and exports a complete route")
    return
end

local function exercise(id, fault, status, detail, trigger, expectedMoves)
    local session, engine = boot(source, id, fault)
    assert(session:GetAttribute("State") == "ready")
    local thread, delay = engine.start()
    if not fault then
        assert(engine.render.subscriptions == 1,
            "ordinary LocalScript must subscribe before the first route wait; state="
            .. tostring(session:GetAttribute("State")) .. "\n" .. table.concat(engine.messages, "\n"))
        assert(engine.binds == 1 and engine.moves == 0)
        assert(#engine.export() == 0 and session:GetAttribute("State") == "running")
        session.Discard:Fire()
        assert(engine.present(), "busy discard must preserve the active controls")
    end
    engine.drain(thread, delay, function()
        if trigger == "startup" or (trigger == "midrun" and engine.moves >= 2) then
            session.Abort:Fire()
            assert(engine.detached(), "Abort must stop both callbacks before route resumes")
            trigger = nil
        end
    end)
    assert(engine.detached(), "observer leaked after " .. id)
    assert((engine.moves > 0) == expectedMoves, "unexpected movement for " .. id)
    if expectedMoves then
        assert(engine.releases == (if fault == "late-release" then 2 else 1), id)
    end
    if status == "complete" then
        engine.failExport = true
        local partial = engine.export()
        assert(#partial == 1 and session:GetAttribute("ExportState") == "error")
        save(partial, "partial-export")
        engine.failExport = false
    end
    local records = engine.export()
    local head = exported(session, records, status, detail)
    if status == "complete" then
        assert(head.renders > 0 and head.renders == head.witnesses and head.markers >= 22)
    end
    save(records, id)
    session.Start:Fire()
    assert(session:GetAttribute("State") == status, "a retry needs a fresh join")
    engine.discard()
    return head
end

assert(exercise("startup-abort", nil, "cancelled", nil, "startup", false).renders == 0)
-- Recover by loading the same bundle in a fresh join after each failed attempt.
assert(exercise("denied-quality", "denied-quality", "error", "SavedQualityLevel unavailable", nil, false).renders == 0)
assert(exercise("denied-render", "denied-render", "error", "PreRender unavailable", nil, false).witnesses == 0)
assert(exercise("partial-bind", "partial", "error", "binding failed after registration", nil, false).renders == 0)
assert(exercise("no-events", "no-events", "error", "no usable route start", nil, false).renders == 0)
assert(exercise("midrun-abort", nil, "cancelled", nil, "midrun", true).renders > 0)
assert(exercise("move-fault", "walk", "error", "MoveTo failed", nil, true).renders > 0)
assert(exercise("render-callback", "render-callback", "callback-error", "invalid render interval", nil, true).renders > 0)
assert(exercise("witness-callback", "witness-callback", "callback-error", "invalid render interval", nil, true).witnesses > 0)
assert(exercise("unbind-fault", "unbind", "error", "transient unbind fault", nil, true).markers >= 22)
assert(exercise("late-release", "late-release", "error", "late movement release fault", nil, true).markers >= 22)
exercise("clean-retry", nil, "complete", nil, nil, true)
print("PASS ordinary bundle startup, preflight/setup errors, callback faults, abort, late cleanup, export and fresh recovery")
