-- Execute the serialized entry points with deterministic signals and a clock.
-- Floor samples come from the serialized primitives. Collision and signal delivery are modeled.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local args = require("@lune/process").args
local place = roblox.deserializePlace(fs.readFile(assert(args[1], "pass the review place")))
local scene = place.Workspace.SixFarmGraybox
local V = roblox.Vector3.new

local function signal()
    local handlers = {}
    return {
        Connect = function(_, callback)
            local key = {}
            handlers[key] = callback
            return {Disconnect = function() handlers[key] = nil end}
        end,
        fire = function(_, ...)
            for key, callback in table.clone(handlers) do
                if handlers[key] then callback(...) end
            end
        end,
        capture = function()
            local _, callback = next(handlers)
            return assert(callback, "missing connection")
        end,
        count = function()
            local count = 0
            for _ in handlers do count += 1 end
            return count
        end,
    }
end

local now, queue = 0, {}
local task = {}
function task.delay(seconds, f)
    local job = {time = now + seconds, run = f}
    table.insert(queue, job)
    return job
end
function task.cancel(job)
    job.run = nil
end
function task.spawn(f)
    return task.delay(0, f)
end
local function run(seconds)
    local limit = now + seconds
    local steps = 0
    while true do
        local best
        for i, job in queue do
            if job.time <= limit and (not best or job.time < queue[best].time) then best = i end
        end
        if not best then break end
        local job = table.remove(queue, best)
        now = math.max(now, job.time)
        if job.run then job.run() end
        steps += 1
        assert(steps < 1000, "unbounded work")
    end
    now = limit
end

local function attributeObject(object)
    local values, changes = {}, {}
    function object:GetAttribute(key) return values[key] end
    function object:GetAttributeChangedSignal(key)
        if not changes[key] then changes[key] = signal() end
        return changes[key]
    end
    function object:SetAttribute(key, value)
        values[key] = value
        self:GetAttributeChangedSignal(key):fire()
    end
    return object
end

local function makeCharacter()
    local root = {CFrame = roblox.CFrame.new(), Size = V(2, 2, 1)}
    function root:IsA(class) return class == "BasePart" end
    local humanoid = {Died = signal(), Health = 100, HipHeight = 2, RootPart = root}
    local model = attributeObject({Humanoid = humanoid, HumanoidRootPart = root, gone = false})
    root.Parent = model
    function model:FindFirstChild(name) return self[name] end
    function model:FindFirstChildOfClass(class) return self[class] end
    function model:PivotTo(frame) root.CFrame = frame end
    function model:GetPivot() return root.CFrame end
    function model:GetBoundingBox() return root.CFrame, V(4, 6, 2) end
    function model:Clone() return makeCharacter() end
    -- Destruction does not synthesize Player.Character signal delivery in the harness.
    function model:Destroy() self.Parent = nil self.gone = true end
    setmetatable(root, {__index = function(_, key)
        if key == "Position" then return root.CFrame.Position end
    end})
    return model
end

local players = {PlayerAdded = signal(), PlayerRemoving = signal(), RespawnTime = 1, CharacterAutoLoads = true}
local connected = {}
function players:GetPlayers() return connected end
function players:CreateHumanoidModelFromDescriptionAsync() return makeCharacter() end
local function makePlayer(id)
    local p = attributeObject({
        Name = "Test" .. id, UserId = id, Parent = players, PlayerGui = {},
        CharacterAdded = signal(), CharacterRemoving = signal(),
    })
    function p:WaitForChild(name) return self[name] end
    setmetatable(p, {
        __index = function(t, key)
            if key == "Character" then return rawget(t, "current") end
        end,
        __newindex = function(t, key, value)
            if key ~= "Character" then rawset(t, key, value) return end
            if value and value:GetAttribute("FountainSlot") ~= nil then
                assert(value.PrimaryPart == value.HumanoidRootPart and value.PrimaryPart.Parent == value,
                    "review avatar must publish with its own HumanoidRootPart as PrimaryPart")
            end
            local old = t.current
            rawset(t, "current", value)
            if old then t.CharacterRemoving:fire(old) end
            if value then t.CharacterAdded:fire(value) end
        end,
    })
    return p
end

local markers, anchors, samples = {}, {}, {}
local groundAt = require("../six-farm-graybox/physical")(scene)
local function rayKey(point)
    return ("%d/%d"):format(math.round(point.X * 1000), math.round(point.Z * 1000))
end
local mode = args[2]
assert(mode == "server" or mode == "client", "pass server or client")
local half = if mode == "server" then 2.5 else 1.5
for i = 0, 5 do
    local marker = assert(scene.Plaza.Slots:FindFirstChild("Slot-" .. i))
    local anchor = assert(marker:GetAttribute("GroundAnchor"))
    markers[i], anchors[i] = marker, anchor
    local frame = roblox.CFrame.lookAt(anchor, anchor + marker.CFrame.LookVector)
    local offsets = {V(0, 0, 0), V(-half, 0, -half), V(-half, 0, half), V(half, 0, -half), V(half, 0, half)}
    for j, offset in offsets do
        local point = if mode == "server" then frame:PointToWorldSpace(offset) else anchor + offset
        local floor = groundAt(point.X, point.Z, anchor.Y, marker.Name .. " runtime sample")
        samples[rayKey(point)] = {part = floor, center = j == 1}
    end
end

local terrain = scene:FindFirstChild("Terrain")
local support, rayCount = "full", 0
local obstructed = {}
local world = {}
function world:FindFirstChild(name)
    return place.Workspace:FindFirstChild(name)
end
function world:Raycast(origin)
    rayCount += 1
    local sample = assert(samples[rayKey(origin)], "unexpected sample at " .. tostring(origin))
    local part = sample.part
    if (support == "full" or (support == "partial" and sample.center)) and part.CanCollide and part.Parent then
        return {Instance = part, Position = V(origin.X, 0, origin.Z), Normal = V(0, 1, 0)}
    end
end
function world:GetPartBoundsInBox(frame)
    for i, anchor in anchors do
        if obstructed[i] and (V(frame.X, 0, frame.Z) - anchor).Magnitude < .001 then
            return {samples[rayKey(anchor)].part}
        end
    end
    return {}
end
local ui
local function newInstance(class)
    local item = {Destroy = function(self) self.Parent = nil end}
    if class == "TextLabel" then ui = item end
    return item
end
local function execute(script)
    luau.load(script.Source, {debugName = script.Name, environment = {
        game = {GetService = function(_, name) return ({Players = players, Workspace = world})[name] end},
        script = {Destroying = signal()},
        task = task, os = {clock = function() return now end},
        Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Enum = roblox.Enum,
        Color3 = roblox.Color3, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2,
        RaycastParams = {new = function() return {} end}, OverlapParams = {new = function() return {} end},
        Instance = {new = newInstance},
    }})()
end
local function nearSlot(character, marker)
    local frame = character.HumanoidRootPart.CFrame
    local ground = marker:GetAttribute("GroundAnchor")
    return (V(frame.X, 0, frame.Z) - ground).Magnitude < .001
        and frame.LookVector:Dot(marker.CFrame.LookVector) > .999
end

local function assertSlot(player, index)
    local character = assert(player.Character, "missing arrival for slot " .. index)
    assert(nearSlot(character, markers[index]), "wrong landing or facing for slot " .. index)
    return character
end

if mode == "server" then
    local scripts = place:FindFirstChild("ServerScriptService")
    local entry = scripts and scripts:FindFirstChild("FountainArrival")
    if entry then
        execute(entry)
    else
        -- Negative control for the accepted scene's single engine start.
        players.PlayerAdded:Connect(function(p)
            local character = makeCharacter()
            character:PivotTo(scene.Plaza.ReviewStart.CFrame + V(0, 3.1, 0))
            p.Character = character
        end)
    end
    local function join(id)
        local player = makePlayer(id)
        table.insert(connected, player)
        players.PlayerAdded:fire(player)
        return player
    end
    local function leave(player)
        player.Parent = nil
        players.PlayerRemoving:fire(player)
        table.remove(connected, assert(table.find(connected, player)))
        assert(player.CharacterAdded:count() == 0 and player.CharacterRemoving:count() == 0, "departure leaked listeners")
    end
    local function fill()
        local joined = {}
        for i = 0, 5 do joined[i] = join(i + 1) end
        run(.1)
        for i, player in joined do assertSlot(player, i) end
        for i, player in joined do
            local character = player.Character
            assert(character:GetAttribute("FountainSlot") == i, "wrong reservation on serialized frame")
            assert((character:GetAttribute("FountainGround") - anchors[i]).Magnitude < .001, "wrong client ground")
        end
        return joined
    end
    local function die(character)
        character.Humanoid.Health = 0
        character.Humanoid.Died:fire()
    end
    local function assertUnavailable(player, context)
        assert(player.Character == nil and player:GetAttribute("FountainStatus") == "Unavailable",
            context .. ": expected no published character and unavailable status")
    end

    local joined = fill()
    local overflow = join(7)
    assertUnavailable(overflow, "six occupied reservations")
    leave(overflow)

    -- All deaths are due together. Deliver duplicate and stale contexts while a
    -- later reset is pending, including a stale CharacterRemoving callback.
    local originals, staleDeaths, staleRemovals = {}, {}, {}
    for i, player in joined do
        originals[i] = player.Character
        staleDeaths[i] = player.Character.Humanoid.Died:capture()
        staleRemovals[i] = player.CharacterRemoving:capture()
        die(player.Character)
        staleDeaths[i]()
        staleRemovals[i](originals[i])
    end
    run(1.1)
    local replacements = {}
    for i, player in joined do
        local replacement = assertSlot(player, i)
        replacements[i] = replacement
        assert(originals[i].gone and replacement ~= originals[i])
        assert(replacement:GetAttribute("FountainToken") > originals[i]:GetAttribute("FountainToken"))
        die(replacement)
        staleDeaths[i]()
        staleRemovals[i](originals[i])
        players.PlayerAdded:fire(player)
    end
    local external = makeCharacter()
    joined[5].Character = external
    staleDeaths[5]()
    run(1.1)
    for i = 0, 4 do
        local replacement = assertSlot(joined[i], i)
        assert(replacements[i].gone and replacement ~= replacements[i])
        staleRemovals[i](replacements[i])
        staleDeaths[i]()
        replacements[i] = replacement
    end
    run(1.1)
    for i = 0, 4 do assert(joined[i].Character == replacements[i], "stale event caused another respawn") end
    assert(joined[5].Character == external and replacements[5].gone and not external:GetAttribute("FountainToken"),
        "a queued respawn replaced an externally supplied character")
    for _, player in joined do leave(player) end
    print("PASS six distinct concurrent arrivals and resets, duplicate/stale callbacks and external replacement")

    for i = 0, 5 do
        joined = fill()
        local player, otherIndex = joined[i], (i + 1) % 6
        local other = joined[otherIndex]
        local old, otherHome = player.Character, other.Character:GetPivot()
        local staleDeath, staleRemoval = old.Humanoid.Died:capture(), player.CharacterRemoving:capture()
        other.Character:PivotTo(old:GetPivot())
        die(old)
        run(1.1)
        assertUnavailable(player, markers[i].Name .. " blocked held reservation")
        assert(old.gone and nearSlot(other.Character, markers[i]), "blocked respawn moved its peer or left the old rig")

        other.Character:PivotTo(otherHome)
        local waiting = join(7)
        assertUnavailable(waiting, "held reservation after failed placement")
        leave(waiting)
        leave(player)
        local rejoined = join(player.UserId)
        staleDeath()
        staleRemoval(old)
        run(1.1)
        local reused = assertSlot(rejoined, i)
        assert(rejoined.Character ~= old and reused:GetAttribute("FountainToken") > old:GetAttribute("FountainToken"))
        joined[i] = rejoined

        leave(other)
        joined[otherIndex] = nil
        obstructed[i] = true
        die(reused)
        run(1.1)
        assertSlot(rejoined, otherIndex)
        local blocked = join(7)
        assertUnavailable(blocked, "sole unreserved slot has a blocker")
        leave(blocked)
        obstructed[i] = nil

        local marker = markers[i]
        local slots = marker.Parent
        marker.Parent = nil
        local missing = join(7)
        assertUnavailable(missing, "sole unreserved slot has no marker")
        leave(missing)
        marker.Parent = slots

        local floor = samples[rayKey(anchors[i])].part
        assert(floor:IsDescendantOf(terrain))
        floor.CanCollide = false
        local disabled = join(7)
        assertUnavailable(disabled, "sole unreserved landing support is disabled")
        leave(disabled)
        floor.CanCollide = true

        support = "partial"
        local partial = join(7)
        assertUnavailable(partial, "sole unreserved landing has incomplete support")
        leave(partial)
        support = "full"

        local recovered = join(7)
        local beforeDeparture = assertSlot(recovered, i)
        local departingDeath = beforeDeparture.Humanoid.Died:capture()
        local departingRemoval = recovered.CharacterRemoving:capture()
        die(beforeDeparture)
        leave(recovered)
        local nextPlayer = join(recovered.UserId)
        local nextArrival = assertSlot(nextPlayer, i)
        departingDeath()
        departingRemoval(beforeDeparture)
        run(1.1)
        assert(nextPlayer.Character == nextArrival and recovered.Character == nil and beforeDeparture.gone,
            "pending respawn survived disconnect or interfered with reused slot")
        joined[otherIndex] = nextPlayer
        for _, current in joined do leave(current) end
        print("PASS " .. marker.Name .. " occupied, held without fallback, pending disconnect and same-ID reuse, reassignment, blocked/missing/disabled/partial and restored")
    end
else
    local starter = place:FindFirstChild("StarterPlayer")
    local scripts = starter and starter:FindFirstChild("StarterPlayerScripts")
    local entry = scripts and scripts:FindFirstChild("FountainReadiness")
    local p = makePlayer(1)
    players.LocalPlayer = p
    local serial = 0
    local function character(i, delayToken)
        serial += 1
        local model = makeCharacter()
        model:PivotTo(roblox.CFrame.new(anchors[i] + V(0, 3, 0)))
        model:SetAttribute("FountainGround", anchors[i])
        if not delayToken then model:SetAttribute("FountainToken", serial) end
        p.Character = model
        return model
    end
    local function shows(fragment)
        return ui and ui.Visible and string.find(ui.Text, fragment, 1, true)
    end

    if entry then execute(entry) end
    for i = 0, 5 do
        local context = markers[i].Name
        support = "missing"
        local original = character(i)
        run(.5)
        assert(shows("Loading fountain ground"), context .. ": missing support looked ready")
        support = "partial"
        run(.5)
        assert(shows("Loading fountain ground"), context .. ": partial support looked ready")
        run(8)
        assert(shows("still loading"), context .. ": delay banner missing")
        support = "full"
        run(1)
        assert(not ui.Visible and p.Character == original, context .. ": in-window recovery failed")
        p:SetAttribute("FountainStatus", "Unavailable")
        assert(not ui.Visible, context .. ": old player status overrode ready character")

        support = "missing"
        local nextCharacter = character(i, true)
        original:SetAttribute("FountainToken", serial + 10)
        p.CharacterAdded:fire(original)
        p.CharacterRemoving:fire(original)
        run(.5)
        assert(ui.Visible, context .. ": stale generation interfered")
        nextCharacter:SetAttribute("FountainToken", serial)
        local count = rayCount
        run(30)
        assert(shows("did not load"), context .. ": hard timeout missing")
        assert(rayCount - count <= 38, context .. ": exceeded bounded missing-support probes")
        assert(nextCharacter:GetAttributeChangedSignal("FountainToken"):count() == 0)
        support = "full"
        count = rayCount
        run(4)
        assert(shows("did not load") and rayCount == count, context .. ": late ground restarted an expired generation")
        p.Character = nil
        assert(shows("No safe"), context .. ": unavailable needs a distinct message")
        local later = character(i)
        assert(not ui.Visible and p.Character == later, context .. ": later character did not recover")

        support = "missing"
        local stalled = character(i)
        run(29)
        assert(shows("still loading"))
        now += 2 -- Model a scheduled callback resuming after its deadline.
        support = "full"
        count = rayCount
        run(0)
        assert(shows("did not load") and rayCount == count and p.Character == stalled,
            context .. ": an overdue callback accepted support after its deadline")
        print("PASS " .. context .. " missing, partial, delayed, in-window recovery, hard timeout and later character recovery")
    end
end
