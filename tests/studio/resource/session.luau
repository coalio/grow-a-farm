local players = game:GetService("Players")
local runService = game:GetService("RunService")
local client = config.side == "client"
assert(runService:IsStudio() and (if client then runService:IsClient() else runService:IsServer()),
    "resource companion requires the matching disposable Studio Play context")

local storage = game:GetService("ReplicatedStorage")
local stats = game:GetService("Stats")
local http = game:GetService("HttpService")
local player = if client then players.LocalPlayer else nil
local parent = script.Parent
local sessionName, gateName = "OneFieldResourceSession", "OneFieldResourceGate"
assert(not parent:FindFirstChild(sessionName), "only one resource companion per side")

local session = Instance.new("Folder")
session.Name = sessionName
local connections = {}
local used, routeBusy, destroyed, exporting = false, false, false, false
local attempt = 0
local capture, metadata, gate, releaseMovement, encoding

local function guid(value)
    return type(value) == "string" and #value == 36 and value:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$")
end

local function hash(payload)
    encoding = encoding or game:GetService("EncodingService")
    local digest = encoding:ComputeStringHash(payload, Enum.HashAlgorithm.Sha256)
    if #digest == 32 then
        digest = digest:gsub(".", function(byte) return string.format("%02x", byte:byte()) end)
    end
    digest = digest:lower()
    assert(#digest == 64 and digest:match("^%x+$"), "unsupported resource checksum representation")
    return digest
end

-- CLIENT_ROUTE_DRIVER

local function release()
    if not releaseMovement then return true end
    local ok = pcall(releaseMovement)
    if ok or pcall(releaseMovement) then releaseMovement = nil end
    return ok
end

local function removeGate()
    if client or not gate then return end
    gate:Destroy()
    gate = nil
end

local function publishTerminal()
    if destroyed then return end
    if client and not routeBusy then
        local ok, value = pcall(http.GenerateGUID, http, false)
        if ok and guid(value) then
            metadata.receipt = value
        else
            capture.status = "fault"
        end
    end
    session:SetAttribute("State", if routeBusy then "stopping" else capture.status)
    session:SetAttribute("Receipt", metadata.receipt)
end

local function stopped()
    if not release() then capture.status = "fault" end
    local ok = pcall(removeGate)
    if not ok then
        capture.status = "fault"
        pcall(removeGate)
    end
    publishTerminal()
end

local function start()
    if destroyed or used then return end
    local list = players:GetPlayers()
    local enrolled = if client then player else list[1]
    if #list ~= 1 or list[1] ~= enrolled or not enrolled then return end

    local id
    if client then
        gate = storage:FindFirstChild(gateName)
        if not gate or not gate:IsA("Folder") or gate:GetAttribute("Place") ~= config.placeSha256
            or gate:GetAttribute("Companion") ~= config.sourceSha256 then return end
        id = gate:GetAttribute("RunId")
    else
        if storage:FindFirstChild(gateName) then return end
        id = http:GenerateGUID(false)
    end
    if not guid(id) then return end

    used, routeBusy = true, client
    metadata = {
        id = id, variant = config.variant, side = config.side,
        placeSha256 = config.placeSha256, sourceSha256 = config.sourceSha256,
        engine = version(), environment = "studio-play",
    }
    capture = Capture.new(if client then 100 else 140, function()
        assert(session.Parent == parent, "resource session removed")
        if client then
            assert(gate.Parent == storage, "server gate closed")
        else
            local current = players:GetPlayers()
            assert(#current == 1 and current[1] == enrolled, "one-player trial changed")
        end
    end, stopped)
    session:SetAttribute("RunId", id)
    session:SetAttribute("State", "running")
    local ok = pcall(function()
        capture.start(Capture.reader(stats, enrolled, client))
        if capture.status ~= "running" then return end
        if client then
            run()
        else
            gate = Instance.new("Folder")
            gate.Name = gateName
            gate:SetAttribute("RunId", id)
            gate:SetAttribute("Place", config.placeSha256)
            gate:SetAttribute("Companion", config.sourceSha256)
            gate.Parent = storage
        end
    end)
    if not ok then capture.stop("fault") end
    if client then
        capture.stop("complete")
        routeBusy = false
        publishTerminal()
        if destroyed then capture, metadata, gate = nil, nil, nil end
    end
end

local function export()
    if destroyed or routeBusy or exporting or attempt >= 2 or not capture or capture.status == "running" then return end
    exporting, attempt = true, attempt + 1
    session:SetAttribute("ExportState", "exporting")
    local sequence = 0
    local function emit(kind, value)
        assert(not destroyed, "resource exporter unloaded")
        sequence += 1
        local envelope = metadata.id .. " " .. config.side .. " " .. sequence .. " "
        local body = kind .. " " .. http:JSONEncode(value)
        local line = "FARMSTATS1 " .. envelope .. hash(envelope .. body) .. " " .. body
        assert(#line <= 896 and not line:find("[\r\n]"), "resource record exceeds message budget")
        print(line)
        if sequence % 32 == 0 then task.wait() end
    end
    local ok = pcall(function()
        assert(hash("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
            "resource checksum preflight failed")
        emit("HEAD", metadata)
        for _, mark in capture.marks do emit("PHASE", mark) end
        for _, row in capture.rows do emit("ROW", row) end
        emit("END", {
            count = #capture.rows, phases = #capture.marks, stopped = capture.stopped,
            status = capture.status, receipt = metadata.receipt,
        })
        assert(not destroyed, "resource exporter unloaded")
        print(string.format("Resource export finished %s %s (%d records)", metadata.id, config.side, sequence))
    end)
    exporting = false
    if destroyed then
        capture, metadata, gate = nil, nil, nil
    else
        session:SetAttribute("ExportState", if ok then "complete" else "error")
    end
end

local function unload(fromSession)
    if destroyed then return end
    destroyed = true
    if capture then capture.stop("cancelled") end
    release()
    pcall(removeGate)
    for _, connection in connections do connection:Disconnect() end
    table.clear(connections)
    if not fromSession then session:Destroy() end
    -- An in-flight route or export releases the last references when it unwinds.
    if not routeBusy and not exporting then capture, metadata, gate = nil, nil, nil end
end

local function command(name, callback)
    local event = Instance.new("BindableEvent")
    event.Name = name
    table.insert(connections, event.Event:Connect(callback))
    event.Parent = session
end

command("Start", start)
command("Abort", function()
    if capture then capture.stop("cancelled") end
end)
if not client then
    command("Finish", function(receipt)
        if capture and capture.status == "running" and guid(receipt) and receipt ~= metadata.id then
            local ok = pcall(capture.check)
            if ok then
                metadata.receipt = receipt
                capture.stop("complete")
            else
                capture.stop("fault")
            end
        end
    end)
end
command("Export", export)
command("Discard", function()
    if not routeBusy and not exporting and (not capture or capture.status ~= "running") then
        if release() and pcall(removeGate) then unload(false) end
    end
end)
table.insert(connections, script.Destroying:Connect(function() unload(false) end))
table.insert(connections, session.Destroying:Connect(function() unload(true) end))
session:SetAttribute("State", "ready")
session.Parent = parent
