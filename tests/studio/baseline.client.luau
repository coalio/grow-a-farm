-- Bundled by bundle.mjs. Install the generated LocalScript in a disposable copy only.
local players = game:GetService("Players")
local runService = game:GetService("RunService")
local http = game:GetService("HttpService")
assert(runService:IsStudio() and runService:IsClient(), "use the disposable Studio play client")
local player = players.LocalPlayer
local playerScripts = script.Parent
assert(not playerScripts:FindFirstChild("OneFieldBaselineSession"), "one baseline harness per client")

local session = Instance.new("Folder")
session.Name = "OneFieldBaselineSession"
local function command(name)
    local event = Instance.new("BindableEvent")
    event.Name = name
    event.Parent = session
    return event
end
local start, abort, dump, discard = command("Start"), command("Abort"), command("Export"), command("Discard")
session:SetAttribute("State", "ready")
session.Parent = playerScripts

local capture, metadata, releaseMovement, destroying, encoding
local used, busy, exporting, destroyed = false, false, false, false

local function stopMovement()
    if not releaseMovement then return end
    local released, detail = pcall(releaseMovement)
    if not released then
        capture.fail(detail)
        released = pcall(releaseMovement)
    end
    if released then releaseMovement = nil end
end
local function hash(payload)
    encoding = encoding or game:GetService("EncodingService")
    local digest = encoding:ComputeStringHash(payload, Enum.HashAlgorithm.Sha256)
    if #digest == 32 then
        digest = digest:gsub(".", function(byte) return string.format("%02x", byte:byte()) end)
    end
    digest = digest:lower()
    assert(#digest == 64 and digest:match("^%x+$"), "unsupported export checksum representation")
    return digest
end

local function run()
    assert(#players:GetPlayers() == 1, "one player required")
    local character = assert(player.Character, "character unavailable")
    local humanoid = assert(character:FindFirstChildOfClass("Humanoid"), "humanoid unavailable")
    local root = assert(humanoid.RootPart, "root unavailable")
    local gui = assert(player:FindFirstChildOfClass("PlayerGui"), "owner GUI unavailable")
    local field = workspace.Farm.Crops
    local soil, pad = field.Soil, field.Delivery
    assert(gui:GetAttribute("AssignedFieldId") == "Crops" and soil:GetAttribute("FieldId") == "Crops"
        and pad:GetAttribute("FieldId") == "Crops" and soil.Size.X == 36 and soil.Size.Z == 36
        and soil.Position.X == -36 and soil.Position.Z == 0 and pad.Size.X == 7 and pad.Size.Z == 7
        and pad.Position.X == -13.5 and pad.Position.Z == 9, "one-field layout changed")
    assert(Vector2.new(root.Position.X, root.Position.Z).Magnitude <= 3, "begin at spawn")
    assert(gui:GetAttribute("FarmStockV1_wheat") == "0,0,0,snapshot", "fresh join stock required")

    local camera = assert(workspace.CurrentCamera, "camera unavailable")
    local viewport = assert(camera.ViewportSize, "viewport unavailable")
    local settings = UserSettings():GetService("UserGameSettings")
    local quality = assert(settings.SavedQualityLevel, "graphics setting unavailable")
    metadata.viewport = tostring(viewport)
    metadata.graphicsSetting = tostring(quality)
    assert(hash("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
        "export checksum preflight failed")

    local function check()
        capture.check()
        assert(#players:GetPlayers() == 1 and player.Character == character and humanoid.RootPart == root
            and humanoid.Health > 0 and root:IsDescendantOf(workspace) and gui.Parent == player
            and soil.Parent == field and pad.Parent == field and field:IsDescendantOf(workspace)
            and gui:GetAttribute("AssignedFieldId") == "Crops", "player, assignment or scene changed")
    end

    local function wait(seconds)
        local deadline = capture.elapsed() + seconds
        while capture.elapsed() < deadline do
            task.wait(math.min(0.1, math.max(0, deadline - capture.elapsed())))
            check()
        end
    end

    local function neutralize()
        if humanoid.RootPart == root and humanoid.Health > 0 and root:IsDescendantOf(workspace) then
            -- Attempt both commands even if one fails. Only touch the original mover.
            local goalOK, goalFailure = pcall(humanoid.MoveTo, humanoid, root.Position)
            local inputOK, inputFailure = pcall(humanoid.Move, humanoid, Vector3.zero)
            assert(goalOK and inputOK, if goalOK then inputFailure else goalFailure)
        end
    end

    local function walk(x, z)
        check()
        releaseMovement = neutralize
        humanoid:MoveTo(Vector3.new(x, root.Position.Y, z))
        local deadline = capture.elapsed() + 8
        while Vector2.new(root.Position.X - x, root.Position.Z - z).Magnitude > 1.35 do
            assert(capture.elapsed() < deadline, string.format("waypoint %.1f,%.1f timed out", x, z))
            task.wait(0.075)
            check()
        end
    end

    local function stock()
        check()
        assert(workspace.CurrentCamera == camera and camera.ViewportSize == viewport
            and settings.SavedQualityLevel == quality, "camera, viewport or graphics setting changed")
        local raw = gui:GetAttribute("FarmStockV1_wheat")
        if type(raw) ~= "string" or #raw > 256 then return nil end
        local revision, carried, stored, action, tail = raw:match("^(%d+),(%d+),(%d+),(%a+)(.*)$")
        if not revision or (action ~= "harvest" and action ~= "deposit" and action ~= "snapshot") then return nil end
        if tail ~= "" and (action ~= "harvest" or not tail:match("^,%d[%d,]*$")) then return nil end
        return { revision = tonumber(revision), carried = tonumber(carried), stored = tonumber(stored), action = action }
    end

    local function cutCount()
        check()
        local count = 0
        for key, value in soil:GetAttributes() do
            local index = tonumber(key:match("^Cut(%d+)$"))
            if index and index < 144 and value == true then count += 1 end
        end
        return count
    end

    capture.run(function()
        if config.observer then
            capture.observe(runService, "OneFieldBaseline-" .. metadata.id, Enum.RenderPriority.First.Value)
        end
        repeat
            task.wait()
            check()
            assert(capture.elapsed() < 2, "no usable route start within two seconds")
        until not config.observer or (capture.count > 0 and capture.witnesses > 0)
        Route.run(capture, config.profile, {
            walk = walk, wait = wait, stock = stock, cutCount = cutCount,
            position = function() return root.Position.X, root.Position.Z end,
        })
    end)
end

start.Event:Connect(function()
    if used then
        warn("Baseline harness already used. Stop Play and start from a fresh join.")
        return
    end
    used, busy = true, true
    session:SetAttribute("State", "running")
    local ok, failure = xpcall(function()
        metadata = {
            id = http:GenerateGUID(false),
            profile = config.profile,
            source = "studio",
            placeSha256 = config.placeSha256,
            sourceSha256 = config.sourceSha256,
            observer = config.observer,
        }
        session:SetAttribute("RunId", metadata.id)
        local capacity = if config.profile == "sustained" then 288000 else 24000
        local durationLimit = if config.profile == "sustained" then 1200 else 100
        capture = Sample.new(os.clock, capacity, 1024, durationLimit, stopMovement)
        metadata.engineVersion = version()
        run()
    end, debug.traceback)
    if not ok and capture then
        capture.detail = Sample.detail(failure)
        capture.stop("error")
    end
    if capture then capture.disconnect() end
    busy = false
    if destroyed then return end
    session:SetAttribute("State", if capture then capture.result else "error")
    session:SetAttribute("Detail", if capture then capture.detail else Sample.detail(failure))
    if capture then
        if capture.detail then warn(capture.detail) end
        print("Baseline capture " .. metadata.id .. " " .. capture.result .. ". Use Export before stopping Play.")
    elseif not ok then
        warn(failure)
    end
end)

-- Opt-in snapshots for a separate cancellation trial. Controls never call this.
local function abortSnapshot()
    local humanoid = assert(player.Character:FindFirstChildOfClass("Humanoid"))
    local root = assert(humanoid.RootPart)
    local function xyz(vector) return { vector.X, vector.Y, vector.Z } end
    return {
        clock = os.clock(),
        position = xyz(root.Position),
        velocity = xyz(root.AssemblyLinearVelocity),
        target = xyz(humanoid.WalkToPoint),
        direction = xyz(humanoid.MoveDirection),
    }
end

abort.Event:Connect(function(observe)
    if not capture or capture.result ~= "running" then return end
    local beforeOK, before
    if observe == true then beforeOK, before = pcall(abortSnapshot) end
    capture.stop("cancelled")
    if observe == true then
        local afterOK, after = pcall(abortSnapshot)
        local report = {
            before = if beforeOK then before else nil,
            after = if afterOK then after else nil,
            status = capture.result,
        }
        session:SetAttribute("AbortObservation", http:JSONEncode(report))
    end
end)

dump.Event:Connect(function()
    if busy or exporting or not capture then
        warn("Baseline export needs a finished capture and an idle exporter.")
        return
    end
    if not capture.disconnect() then
        session:SetAttribute("ExportState", "error")
        warn("Baseline export blocked by incomplete observer teardown.")
        return
    end
    exporting = true
    session:SetAttribute("State", capture.result)
    session:SetAttribute("Detail", capture.detail)
    session:SetAttribute("ExportState", "exporting")
    local printed = 0
    print("Baseline export starting for " .. metadata.id)
    local ok, failure = pcall(function()
        Export.write(capture, metadata, function(value) return http:JSONEncode(value) end,
            hash,
            function(line)
                print(line)
                printed += 1
                if printed % 32 == 0 then task.wait() end
            end)
    end)
    exporting = false
    session:SetAttribute("ExportState", if ok then "complete" else "error")
    if ok then
        print("Baseline export finished for " .. metadata.id .. " (" .. printed .. " records)")
    else
        warn("Incomplete baseline export: " .. tostring(failure))
    end
end)

discard.Event:Connect(function()
    if busy or exporting then
        warn("Abort the capture and wait for it or the export to finish before discarding.")
        return
    end
    if capture and not capture.disconnect() then
        warn("Baseline observer teardown incomplete. Stop Play.")
        return
    end
    stopMovement()
    if releaseMovement then
        warn("Baseline movement cleanup incomplete. Stop Play.")
        return
    end
    capture, metadata = nil, nil
    destroying:Disconnect()
    session:Destroy()
end)

destroying = script.Destroying:Once(function()
    destroyed = true
    if capture and capture.result == "running" then
        capture.stop("cancelled")
    else
        stopMovement()
    end
    if capture then capture.disconnect() end
    session:Destroy()
end)
