-- Diagnostic-only LocalScript. Run in ReplicatedFirst during local Studio tests.
local players = game:GetService("Players")
local run = game:GetService("RunService")
local start = os.clock()
local last
local function record()
    local player = players.LocalPlayer
    local gui = player and player:FindFirstChildOfClass("PlayerGui")
    local char = player and player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    local cam = workspace.CurrentCamera
    local field = workspace:FindFirstChild("Field")
    local state = string.format("cover=%s field=%s floor=%s type=%s proj=%s",
        tostring(gui and gui:FindFirstChild("FieldLoading") ~= nil),
        tostring(field and #field:GetChildren()), humanoid and humanoid.FloorMaterial.Name or "-",
        cam and cam.CameraType.Name or "-", cam and cam.ProjectionType.Name or "-")
    if state ~= last then
        print(string.format("SpawnTrace +%.3f %s root=%s", os.clock() - start, state, tostring(root and root.Position)))
        last = state
    end
end
record()
run:BindToRenderStep("JoinMonitor", Enum.RenderPriority.Last.Value, function()
    record()
    if os.clock() - start > 5 then run:UnbindFromRenderStep("JoinMonitor") end
end)
