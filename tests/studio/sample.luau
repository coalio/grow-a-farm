-- Three seconds at rest. Stats include Studio overhead.
local stats = game:GetService("Stats")
local frames = {}
local connection = game:GetService("RunService").Heartbeat:Connect(function(dt)
    table.insert(frames, dt * 1000)
end)
task.wait(3)
connection:Disconnect()
table.sort(frames)
return game.HttpService:JSONEncode({
    count = #frames, heartbeatP95 = frames[math.ceil(#frames * 0.95)],
    memoryMb = stats:GetTotalMemoryUsageMb(), instances = stats.InstanceCount,
    recvKbps = stats.DataReceiveKbps, sendKbps = stats.DataSendKbps, version = version(),
})
