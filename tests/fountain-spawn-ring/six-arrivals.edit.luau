-- Read the 0101-1951 operator procedure before arming this pasted Edit snippet.
local ATTENDED = false
assert(ATTENDED, "Requires Amber's allocation and an attended disposable Edit copy")

local run = game:GetService("RunService")
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local serverScripts = game:GetService("ServerScriptService")
local starterScripts = game:GetService("StarterPlayer").StarterPlayerScripts
local tests = game:GetService("StudioTestService")
assert(run:IsStudio() and run:IsEdit() and tests.EditModeActive and #players:GetPlayers() == 0
    and game.PlaceId == 0 and game.GameId == 0, "Use the exact offline idle Edit copy")
assert(workspace:FindFirstChild("SixFarmGraybox") and serverScripts:FindFirstChild("FountainArrival")
    and starterScripts:FindFirstChild("FountainCamera") and starterScripts:FindFirstChild("FountainReadiness"),
    "Missing reviewed fountain mounts")
assert(not serverScripts:FindFirstChild("COA48PartyServer")
    and not starterScripts:FindFirstChild("COA48PartyClient")
    and not storage:FindFirstChild("COA48PartyProbe"), "Scenario already installed")

local serverSource = [=[
local function matches(request, epoch, kind, token, character, root, current)
    if not request or request.epoch ~= epoch or not current
        or current.character ~= character or current.root ~= root or current.token ~= token
        or current.slot ~= request.before.slot then return false end
    if kind == "armed" then
        return request.reset and not request.armed and character == request.before.character
            and root == request.before.root and token == request.before.token
    end
    if kind ~= "sample" or request.sample then return false end
    if request.reset then
        return request.armed and request.killed and character ~= request.before.character
            and root ~= request.before.root and token > request.before.token
    end
    return character == request.before.character and root == request.before.root and token == request.before.token
end

local players = game:GetService("Players")
local tests = game:GetService("StudioTestService")
assert(game:GetService("RunService"):IsStudio() and tests:GetTestArgs() == "COA48Party1951")
local COUNT = 6
local deadline = os.clock() + 220
local remote = Instance.new("RemoteEvent")
remote.Name = "COA48PartyProbe"
local hello, requests, connections = {}, {}, {}
local departed = false
local failure = "scenario initialization"
local epoch = 0

local function check(condition, reason)
    if not condition then
        failure = reason
        error("scenario assertion", 0)
    end
end

local function untilReady(seconds, predicate, reason)
    local limit = math.min(deadline, os.clock() + seconds)
    while os.clock() < limit do
        check(not departed, "a client left during the scenario")
        local value = predicate()
        if value then return value end
        task.wait(.1)
    end
    check(false, reason)
end

local function captureWindow(seconds)
    local finish = os.clock() + seconds
    untilReady(seconds + 1, function() return os.clock() >= finish end, "capture window interrupted or out of time")
end

local function integer(value, low, high)
    return type(value) == "number" and value % 1 == 0 and value >= low and value <= high
end

local function current(player)
    local character = player.Character
    local root = character and character.PrimaryPart
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local slot = character and character:GetAttribute("FountainSlot")
    local token = character and character:GetAttribute("FountainToken")
    if not root or root ~= character:FindFirstChild("HumanoidRootPart") or root.Parent ~= character
        or character.Parent ~= workspace or not humanoid or not integer(slot, 0, 5)
        or not integer(token, 1, 2147483647) then return nil end
    return {character = character, root = root, humanoid = humanoid, slot = slot, token = token}
end

local function vector(value, kind, bound)
    return typeof(value) == kind and value.Magnitude <= bound
end

local function sampleValid(data, state, reset)
    return type(data) == "table"
        and vector(data.focus, "Vector3", 1000) and vector(data.position, "Vector3", 1000)
        and (data.position - state.root.Position).Magnitude < 1
        and (data.focus - Vector3.new(data.position.X, 3, data.position.Z)).Magnitude < .15
        and vector(data.viewport, "Vector2", 50000) and data.viewport.X > 0 and data.viewport.Y > 0
        and (data.projection == "Orthographic" or data.projection == "Perspective" or data.projection == "unknown")
        and vector(data.screen, "Vector2", 10) and vector(data.exit, "Vector2", 10)
        and data.exit.Magnitude > .01
        and integer(data.gap, 0, 100000) and integer(data.noCamera, 0, 100000)
        and type(data.drift) == "number" and data.drift >= 0 and data.drift <= .15
        and (reset or (data.gap == 0 and data.drift == 0))
end

-- The engine supplies the sender. No claimed player or slot is used as a key.
local function reply(player, kind, receivedEpoch, token, character, root, data)
    if player.Parent ~= players then return end
    if kind == "hello" and epoch == 0 and #players:GetPlayers() <= COUNT then
        hello[player] = true
        return
    end
    local request = requests[player]
    if not request or request.epoch ~= receivedEpoch or request.sample
        or (kind == "armed" and request.armed) or (kind ~= "armed" and kind ~= "sample") then return end
    local state = current(player)
    if not matches(request, receivedEpoch, kind, token, character, root, state) then return end
    if kind == "armed" then
        if sampleValid(data, state, false) then request.armed = data.focus end
    elseif sampleValid(data, state, request.reset) then
        request.sample = data
        request.character = character
        request.root = root
        request.token = token
    end
end

local function run()
    local scene = workspace.SixFarmGraybox
    local plaza = scene.Plaza
    local terrain = scene.Terrain
    local params = RaycastParams.new()
    params.RespectCanCollide = true
    local bySlot, previous, directions = {}, {}, {}
    local roster = untilReady(40, function()
        local joined = players:GetPlayers()
        if #joined ~= COUNT then return end
        for _, player in joined do
            if not hello[player] or not current(player) then return end
        end
        return joined
    end, "six real ready clients did not join")

    local function inspect()
        check(#players:GetPlayers() == COUNT and not departed, "six-player cohort changed")
        local states, slots, tokens = {}, {}, {}
        for _, player in roster do
            check(player.Parent == players, "cohort membership changed")
            local state = current(player)
            if not state or state.humanoid.Health <= 0 or player:GetAttribute("FountainStatus") ~= "Placed" then return end
            local slot = state.slot
            check(not slots[slot] and not tokens[state.token], "duplicate slot or placement token")
            slots[slot], tokens[state.token] = true, true
            check(not bySlot[slot] or bySlot[slot] == player, "slot ownership changed")
            local ground = plaza.Slots["Slot-" .. slot]:GetAttribute("GroundAnchor")
            local offset = ground - plaza.FountainFootprint.Position
            local outward = Vector3.new(offset.X, 0, offset.Z).Unit
            local pos = state.root.Position
            local flat = Vector3.new(pos.X, ground.Y, pos.Z)
            local lift = state.humanoid.HipHeight + state.root.Size.Y / 2
            if (flat - ground).Magnitude > .75 or math.abs(pos.Y - ground.Y - lift) > .35
                or state.root.CFrame.LookVector:Dot(outward) < .99 then return end
            for _, other in states do
                local gap = pos - other.root.Position
                check(Vector2.new(gap.X, gap.Z).Magnitude >= 8, "arrival roots too close")
            end
            params.FilterDescendantsInstances = {state.character}
            for _, shift in {Vector3.zero, Vector3.new(2, 0, 2), Vector3.new(2, 0, -2),
                Vector3.new(-2, 0, 2), Vector3.new(-2, 0, -2)} do
                local hit = workspace:Raycast(flat + shift + Vector3.new(0, 2, 0), Vector3.new(0, -2.15, 0), params)
                local floor = hit and hit.Instance
                if not floor or not floor:IsA("BasePart") or not floor.Anchored
                    or not floor.CanCollide or not floor:IsDescendantOf(terrain)
                    or not (floor.Name:match("^Ring%-") or floor.Name:match("^Plaza%-"))
                    or hit.Normal.Y < .99 or math.abs(hit.Position.Y - ground.Y) > .05 then return end
            end
            check(state.character:GetAttribute("FountainGround") == ground, "placement anchor mismatch")
            states[player], directions[slot] = state, outward
        end
        return states
    end

    local function phase(label, slots)
        epoch += 1
        local reset = slots ~= nil
        local batch = {}
        for slot = 0, COUNT - 1 do
            if not reset or table.find(slots, slot) then
                local player = bySlot[slot]
                local before = previous[player]
                local request = {epoch = epoch, before = before, reset = reset}
                requests[player], batch[slot] = request, player
                remote:FireClient(player, epoch, reset, slot, before.token, directions[slot])
            end
        end
        if reset then
            untilReady(8, function()
                for _, player in batch do
                    if not requests[player].armed then return end
                end
                return true
            end, "missing fresh pre-death client focus sample")
            for _, player in batch do
                local request = requests[player]
                local state = current(player)
                check(state and state.character == request.before.character and state.root == request.before.root
                    and state.token == request.before.token and state.humanoid.Health > 0, "old character changed before death")
                table.insert(connections, state.humanoid.Died:Once(function() request.died = true end))
            end
            -- A pair dies in one server turn with no yield between health writes.
            for _, player in batch do
                local request = requests[player]
                request.killed = true
                request.before.humanoid.Health = 0
            end
        end

        local settled = untilReady(18, function()
            for _, player in batch do
                local request = requests[player]
                if not request.sample or (reset and not request.died) then return end
            end
            local states = inspect()
            if not states then return end
            for _, player in roster do
                local state, before = states[player], previous[player]
                local request = requests[player]
                if request then
                    if request.character ~= state.character or request.root ~= state.root
                        or request.token ~= state.token then return end
                else
                    check(state.character == before.character and state.root == before.root and state.token == before.token,
                        "untargeted character changed")
                end
            end
            return states
        end, "missing current grounded arrival or bound client sample")
        for slot = 0, COUNT - 1 do
            local player = batch[slot]
            if player then
                local state, request = settled[player], requests[player]
                local d = request.sample
                local old = request.armed or d.focus
                print(("[COA48] %s slot %d token %d -> %d focus %.2f/%.2f/%.2f -> %.2f/%.2f/%.2f "
                    .. "facing %.3f/%.3f viewport %dx%d projection %s avatar %.3f/%.3f outward delta %.3f/%.3f "
                    .. "gap %d drift %.3f no-camera %d")
                    :format(label, slot, request.before.token, state.token, old.X, old.Y, old.Z, d.focus.X, d.focus.Y, d.focus.Z,
                        state.root.CFrame.LookVector.X, state.root.CFrame.LookVector.Z,
                        d.viewport.X, d.viewport.Y, d.projection, d.screen.X, d.screen.Y, d.exit.X, d.exit.Y,
                        d.gap, d.drift, d.noCamera))
            end
        end
        table.clear(requests)
        previous = settled
    end

    previous = untilReady(12, inspect, "initial facing, support or separation did not settle")
    for player, state in previous do bySlot[state.slot] = player end
    phase("join", nil)
    print("[COA48] Join capture window 25 s. Keep all clients parked.")
    captureWindow(25)
    phase("paired death", {0, 1})
    for slot = 2, 5 do phase("single death", {slot}) end
    print("[COA48] Replacement capture and ordinary steering window 70 s.")
    captureWindow(70)
    check(not departed and #players:GetPlayers() == COUNT, "cohort changed during attended capture")
end

local ok = pcall(function()
    table.insert(connections, players.PlayerRemoving:Connect(function(player)
        hello[player] = nil
        departed = true
    end))
    table.insert(connections, remote.OnServerEvent:Connect(reply))
    remote.Parent = game:GetService("ReplicatedStorage")
    run()
end)
for _, connection in connections do connection:Disconnect() end
remote:Destroy()
local ended = pcall(function()
    tests:EndTest(ok and "PASS COA48 telemetry only" or ("FAIL COA48 " .. failure))
end)
if not ended then warn("[COA48] EndTest unavailable. Operator stop required.") end
]=]

local clientSource = [=[
local run = game:GetService("RunService")
if not run:IsStudio() or not run:IsClient() then return end
local player = game:GetService("Players").LocalPlayer
local remote = game:GetService("ReplicatedStorage"):WaitForChild("COA48PartyProbe", 45)
if not remote or not remote:IsA("RemoteEvent") then return end
local binding = "COA48PartyCameraProbe"
local timer
local lastEpoch = 0

local function stop()
    run:UnbindFromRenderStep(binding)
    if timer then task.cancel(timer) end
    timer = nil
end

local listener = remote.OnClientEvent:Connect(function(epoch, reset, slot, oldToken, outward)
    if epoch <= lastEpoch then return end
    lastEpoch = epoch
    stop()
    local armed, gap, noCamera, drift, lastFocus = false, 0, 0, 0, nil
    timer = task.delay(27, function()
        timer = nil
        stop()
    end)
    run:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value + 2, function()
        local character = player.Character
        local root = character and character.PrimaryPart
        local camera = workspace.CurrentCamera
        if not camera then
            noCamera += 1
            return
        end
        local focus = camera.Focus.Position
        if not root then
            if armed and lastFocus then
                gap += 1
                drift = math.max(drift, (focus - lastFocus).Magnitude)
            end
            return
        end
        local position = root.Position
        local token = character:GetAttribute("FountainToken")
        if reset and armed and token == oldToken then lastFocus = focus end
        if camera.CameraType ~= Enum.CameraType.Scriptable
            or camera.CFrame.LookVector:Dot(-Vector3.one.Unit) < .999
            or root ~= character:FindFirstChild("HumanoidRootPart")
            or character:GetAttribute("FountainSlot") ~= slot or type(token) ~= "number"
            or (focus - Vector3.new(position.X, 3, position.Z)).Magnitude >= .15 then return end
        local arming = reset and not armed
        if arming or not reset then
            if token ~= oldToken then return end
        elseif token <= oldToken then
            return
        end
        local viewport = camera.ViewportSize
        if viewport.X <= 0 or viewport.Y <= 0 then return end
        local at = camera:WorldToViewportPoint(position)
        local out = camera:WorldToViewportPoint(position + outward * 12)
        if at.Z <= 0 or out.Z <= 0 then return end
        local projection = "unknown"
        local readable, value = pcall(function() return camera.ProjectionType.Name end)
        if readable and (value == "Orthographic" or value == "Perspective") then projection = value end
        remote:FireServer(arming and "armed" or "sample", epoch, token, character, root, {
            focus = focus, position = position, viewport = viewport, projection = projection,
            screen = Vector2.new(at.X / viewport.X, at.Y / viewport.Y),
            exit = Vector2.new((out.X - at.X) / viewport.X, (out.Y - at.Y) / viewport.Y),
            gap = gap, drift = drift, noCamera = noCamera,
        })
        if arming then
            lastFocus, armed, noCamera = focus, true, 0
            return
        end
        print(("[COA48] %s slot %d token %d"):format(reset and "replacement" or "join", slot, token))
        stop()
    end)
end)
remote.Destroying:Once(function()
    listener:Disconnect()
    stop()
end)
remote:FireServer("hello")
]=]

local temporary = {}
local function cleanup()
    for _, item in temporary do item:Destroy() end
    table.clear(temporary)
end
local function install(class, name, source, parent)
    local item = Instance.new(class)
    table.insert(temporary, item)
    item.Name = name
    item.Source = source
    item.Parent = parent
end

-- The engine owns its yielding test call. If startup wedges, clean only our Edit
-- objects when the scheduler permits and leave session Stop to the operator.
local expired = false
local watchdog = task.delay(240, function()
    expired = true
    cleanup()
    warn("[COA48] Test call exceeded four minutes. Use owned Studio Stop and discard.")
end)
local ok, result = pcall(function()
    install("Script", "COA48PartyServer", serverSource, serverScripts)
    install("LocalScript", "COA48PartyClient", clientSource, starterScripts)
    return tests:ExecuteMultiplayerTestAsync(6, "COA48Party1951")
end)
if not expired then task.cancel(watchdog) end
cleanup()
assert(ok and not expired, "COA48 test unavailable or interrupted. Use operator procedure.")
local safeFailure = type(result) == "string" and string.match(result, "^FAIL COA48 [%w %-]+$") and result
assert(result == "PASS COA48 telemetry only", safeFailure or "COA48 ended without the telemetry result")
print(result)
return result
