-- Run on the Studio playtest client after spawn. Moves only the test character.
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local character = player.Character
local root = character.HumanoidRootPart
local humanoid = character.Humanoid
local camera = workspace.CurrentCamera
local field = workspace.Field
local origin = character:GetPivot()
local maxExtent, minPeak, maxReach = 0, math.huge, 0
local frames = {}
local cases = 0
local function checkView()
    assert(camera.CameraType == Enum.CameraType.Scriptable)
    assert((camera.CFrame.LookVector + Vector3.one.Unit).Magnitude < 0.001)
    local p = root.Position
    assert((camera.Focus.Position - Vector3.new(p.X, 3, p.Z)).Magnitude < 0.15, "camera follow")
    local size = camera.ViewportSize
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = {field.Grass}
    for _, x in {0, size.X} do
        for _, y in {0, size.Y} do
            local ray = camera:ViewportPointToRay(x, y)
            local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
            assert(hit and math.abs(hit.Position.Y) < 0.01, "field edge exposed")
            maxExtent = math.max(maxExtent, math.abs(hit.Position.X), math.abs(hit.Position.Z))
        end
    end
end

local function attempt(x, z)
    local direction = Vector3.new(x, 0, z)
    character:PivotTo(CFrame.new(direction * 123 + Vector3.new(0, origin.Y, 0)))
    root.AssemblyLinearVelocity = Vector3.zero
    task.wait(0.25)
    assert(humanoid.FloorMaterial == Enum.Material.Grass, "expected grass underfoot")
    local initialY = root.Position.Y
    local peak = 0
    local start = os.clock()
    run:BindToRenderStep("BoundaryInput", Enum.RenderPriority.Input.Value + 1, function()
        humanoid:Move(direction.Unit)
        if os.clock() - start < 0.1 then humanoid.Jump = true end
    end)
    repeat
        run.PostSimulation:Wait()
        local p = root.Position
        local extent = math.max(math.abs(p.X), math.abs(p.Z))
        assert(extent < 128, "escaped at " .. tostring(p))
        maxReach = math.max(maxReach, extent)
        peak = math.max(peak, p.Y - initialY)
    until os.clock() - start > 1
    run:UnbindFromRenderStep("BoundaryInput")
    humanoid:Move(Vector3.zero)
    task.wait(0.1)
    assert(peak > 3, "jump did not leave the ground")
    minPeak = math.min(minPeak, peak)
    local p = root.Position
    assert((x == 0 or x * p.X > 126) and (z == 0 or z * p.Z > 126), "did not reach boundary " .. tostring(p))
    checkView()
    cases += 1
end

local connection = run.PreRender:Connect(function(dt)
    table.insert(frames, dt * 1000)
end)
local ok, err = pcall(function()
    for _, d in {{1,0}, {-1,0}, {0,1}, {0,-1}, {1,1}, {-1,1}, {1,-1}, {-1,-1}} do
        attempt(d[1], d[2])
    end
end)
connection:Disconnect()
if not ok then run:UnbindFromRenderStep("BoundaryInput") end
humanoid:Move(Vector3.zero)
character:PivotTo(origin)
assert(ok, err)
table.sort(frames)
local function ms(fraction)
    return frames[math.ceil(#frames * fraction)]
end
return string.format("%s, %s: %d jumps, minimum rise %.2f, max |root axis| %.2f, max |screen corner axis| %.2f, %d frames p50/p95/p99 %.2f/%.2f/%.2f ms",
    camera.ProjectionType.Name, tostring(camera.ViewportSize), cases, minPeak, maxReach, maxExtent, #frames, ms(0.5), ms(0.95), ms(0.99))
