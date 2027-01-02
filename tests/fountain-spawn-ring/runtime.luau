-- Execute the serialized entry points with deterministic signals and a clock.
-- Spatial queries are fixtures here. place.luau checks the as-built geometry.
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
        now = job.time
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
    function model:FindFirstChild(name) return self[name] end
    function model:FindFirstChildOfClass(class) return self[class] end
    function model:PivotTo(frame) root.CFrame = frame end
    function model:GetPivot() return root.CFrame end
    function model:GetBoundingBox() return root.CFrame, V(4, 6, 2) end
    function model:Clone() return makeCharacter() end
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
    function p:FindFirstChildOfClass(class) return self[class] end
    setmetatable(p, {
        __index = function(t, key)
            if key == "Character" then return rawget(t, "current") end
        end,
        __newindex = function(t, key, value)
            if key ~= "Character" then rawset(t, key, value) return end
            local old = t.current
            rawset(t, "current", value)
            if old then t.CharacterRemoving:fire(old) end
            if value then t.CharacterAdded:fire(value) end
        end,
    })
    return p
end

local floor = {Anchored = true, CanCollide = true, Name = "Ring-1"}
local support, obstruction, rayCount = true, false, 0
local world = {}
function floor:IsDescendantOf(ancestor) return ancestor == scene:FindFirstChild("Terrain") end
function floor:IsA(class) return class == "BasePart" end
function world:FindFirstChild(name)
    return place.Workspace:FindFirstChild(name)
end
function world:Raycast(origin)
    rayCount += 1
    if support == true or (support == "partial" and origin.Z <= 0) then
        return {Instance = floor, Position = V(origin.X, 0, origin.Z), Normal = V(0, 1, 0)}
    end
end
function world:GetPartBoundsInBox()
    return if obstruction then {floor} else {}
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

if args[2] == "server" then
    local scripts = place:FindFirstChild("ServerScriptService")
    local entry = scripts and scripts:FindFirstChild("FountainArrival")
    if entry then
        execute(entry)
    else
        -- Model the frozen scene's single engine start.
        players.PlayerAdded:Connect(function(p)
            local character = makeCharacter()
            character:PivotTo(scene.Plaza.ReviewStart.CFrame + V(0, 3.1, 0))
            p.Character = character
        end)
    end
    local joined = {}
    for i = 1, 7 do
        joined[i] = makePlayer(i)
        table.insert(connected, joined[i])
        players.PlayerAdded:fire(joined[i])
    end
    run(.1)
    for i = 1, 6 do
        assert(nearSlot(assert(joined[i].Character, "missing arrival"), scene.Plaza.Slots["Slot-" .. i-1]),
            "arrival " .. i .. " does not occupy its distinct slot")
    end
    assert(not joined[7].Character and joined[7]:GetAttribute("FountainStatus") == "Unavailable",
        "capacity overflow failed closed")
    local p = joined[3]
    local original = p.Character
    local oldToken = assert(original:GetAttribute("FountainToken"))
    local staleDied = original.Humanoid.Died:capture()
    original.Humanoid.Health = 0
    original.Humanoid.Died:fire()
    original.Humanoid.Died:fire()
    run(1.1)
    local replacement = assert(p.Character)
    assert(replacement ~= original and original.gone and replacement:GetAttribute("FountainToken") > oldToken)
    assert(nearSlot(replacement, scene.Plaza.Slots["Slot-2"]))
    staleDied()
    players.PlayerAdded:fire(p)
    run(2)
    assert(p.Character == replacement, "stale death or duplicate join relocated the new character")
    local replacedPlayer = joined[5]
    local displaced = replacedPlayer.Character
    displaced.Humanoid.Died:fire()
    local external = makeCharacter()
    replacedPlayer.Character = external
    run(1.1)
    assert(replacedPlayer.Character == external and displaced.gone and not external:GetAttribute("FountainToken"),
        "a queued respawn replaced an externally supplied character")
    local leaving, leaveStale = joined[4], joined[4].Character.Humanoid.Died:capture()
    leaving.Parent = nil
    players.PlayerRemoving:fire(leaving)
    leaveStale()
    assert(leaving.CharacterAdded:count() == 0 and leaving.CharacterRemoving:count() == 0, "departure leaked listeners")
    local newcomer = makePlayer(8)
    players.PlayerAdded:fire(newcomer)
    run(.1)
    assert(nearSlot(assert(newcomer.Character), scene.Plaza.Slots["Slot-3"]), "departure did not free slot")
    newcomer.Parent = nil
    players.PlayerRemoving:fire(newcomer)
    joined[1].Character:PivotTo(replacement.HumanoidRootPart.CFrame + V(0, 0, 0))
    replacement.Humanoid.Health = 0
    replacement.Humanoid.Died:fire()
    run(1.1)
    assert(nearSlot(assert(p.Character), scene.Plaza.Slots["Slot-3"]), "unsafe occupied slot was reused")
    obstruction = true
    local blocked = makePlayer(9)
    players.PlayerAdded:fire(blocked)
    run(10)
    assert(not blocked.Character and blocked:GetAttribute("FountainStatus") == "Unavailable")
    obstruction = false
    support = false
    local unsupported = makePlayer(10)
    players.PlayerAdded:fire(unsupported)
    run(10)
    assert(not unsupported.Character and unsupported:GetAttribute("FountainStatus") == "Unavailable")
    support = true
    local freeMarker = scene.Plaza.Slots["Slot-2"]
    freeMarker:Destroy()
    local missing = makePlayer(11)
    players.PlayerAdded:fire(missing)
    run(.1)
    assert(not missing.Character and missing:GetAttribute("FountainStatus") == "Unavailable",
        "missing marker used the provisional start")
    print("PASS six simultaneous arrivals, no slot, respawn, duplicate/stale/external replacements, departure, occupied slot and missing/unsafe support")
elseif args[2] == "client" then
    local starter = place:FindFirstChild("StarterPlayer")
    local scripts = starter and starter:FindFirstChild("StarterPlayerScripts")
    local entry = scripts and scripts:FindFirstChild("FountainReadiness")
    local p = makePlayer(1)
    players.LocalPlayer = p
    local ground = scene.Plaza.Slots["Slot-0"]:GetAttribute("GroundAnchor")
    local function character(token)
        local model = makeCharacter()
        model:PivotTo(roblox.CFrame.new(ground + V(0, 3, 0)))
        model:SetAttribute("FountainGround", ground)
        model:SetAttribute("FountainToken", token)
        p.Character = model
        return model
    end
    support = false
    if entry then execute(entry) end
    local original = character(1)
    run(.5)
    assert(ui and ui.Visible, "missing local support was presented as ready")
    support = "partial"
    run(.5)
    assert(ui.Visible, "partial local support was presented as ready")
    run(9)
    assert(ui.Visible and ui.Text:find("still", 1, true), "timeout must show delayed local readiness")
    support = true
    run(2)
    assert(not ui.Visible, "late local support did not recover")
    p:SetAttribute("FountainStatus", "Unavailable")
    assert(not ui.Visible, "an older player status overrode current character readiness")
    support = false
    local nextCharacter = character(nil)
    original:SetAttribute("FountainToken", 7)
    run(.5)
    assert(ui.Visible, "stale token made the new character ready")
    nextCharacter:SetAttribute("FountainToken", 2)
    support = true
    run(1)
    assert(not ui.Visible and original:GetAttributeChangedSignal("FountainToken"):count() == 0,
        "current generation did not recover or old observation leaked")
    support = false
    character(3)
    run(90)
    local count = rayCount
    run(90)
    assert(ui.Visible and rayCount == count, "client must stop probing at the recovery limit")
    p.Character = nil
    assert(ui.Visible and ui.Text:find("No safe", 1, true), "no-character fallback needs a distinct message")
    print("PASS local missing and partial support, timeout, late recovery, current token, cleanup and probe cap")
else
    error("pass server or client")
end
