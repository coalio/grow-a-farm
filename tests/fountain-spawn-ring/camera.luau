-- Run the reopened LocalScript and its packaged ModuleScript at the modeled engine boundary.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local args = require("@lune/process").args

local place = roblox.deserializePlace(fs.readFile(assert(args[1], "pass the review place")))
local bootstrap = place.StarterPlayer.StarterPlayerScripts.FountainCamera
local cameraModule = bootstrap:FindFirstChild("isometric-camera")
assert(bootstrap:IsA("LocalScript") and cameraModule and cameraModule:IsA("ModuleScript"))

local V = roblox.Vector3.new
local V2 = roblox.Vector2.new
local enum = {
    CameraType = roblox.Enum.CameraType,
    FieldOfViewMode = roblox.Enum.FieldOfViewMode,
    RenderPriority = roblox.Enum.RenderPriority,
    -- Projection may be unavailable in a real client. Model the options and camera below.
    OrthographicMode = {Diagonal = "Diagonal"},
    ProjectionType = {Orthographic = "Orthographic", Perspective = "Perspective"},
}

local workspace, player = {}, {}
local runService, bindings = {}, {}
local bindCount, unbindCount = 0, 0
function runService:BindToRenderStep(name, priority, callback)
    assert(name == "FarmIsometricCamera" and priority == enum.RenderPriority.Camera.Value + 1)
    assert(not next(bindings), "another camera callback was bound")
    bindings[name] = callback
    bindCount += 1
end
function runService:UnbindFromRenderStep(name)
    assert(bindings[name], "cleanup unbound a missing camera callback")
    bindings[name] = nil
    unbindCount += 1
end
local function render()
    for _, callback in bindings do callback() end
end

local teardown
local services = {Players = {LocalPlayer = player}, Workspace = workspace, RunService = runService}
local env = {
    game = {GetService = function(_, name) return assert(services[name], name) end},
    CFrame = roblox.CFrame,
    Vector2 = roblox.Vector2,
    Vector3 = roblox.Vector3,
    Enum = enum,
}
local loads = 0
luau.load(bootstrap.Source, {debugName = bootstrap.Name, environment = setmetatable({
    script = {
        FindFirstChild = function(_, name) return bootstrap:FindFirstChild(name) end,
        Destroying = {Once = function(_, callback)
            assert(not teardown, "duplicate teardown")
            teardown = callback
        end},
    },
    require = function(child)
        assert(child == cameraModule and loads == 0, "unexpected module require")
        loads += 1
        return luau.load(child.Source, {debugName = child.Name, environment = env})()
    end,
}, {__index = env})})()
assert(loads == 1 and bindCount == 1 and teardown, "bootstrap did not start one persistent controller")
render() -- CurrentCamera and character are both absent.

local function newCamera(viewport, projection)
    local fields = {ViewportSize = viewport, ProjectionType = enum.ProjectionType.Perspective}
    local writes = {}
    local camera = setmetatable({}, {
        __index = fields,
        __newindex = function(_, key, value)
            writes[key] = (writes[key] or 0) + 1
            if key == "ProjectionType" and projection ~= "accept" then
                assert(projection == "ignore", "projection is unavailable")
                return
            end
            fields[key] = value
        end,
    })
    return camera, writes
end

local function assertView(camera, at)
    local focus = V(at.X, 3, at.Z)
    assert((camera.Focus.Position - focus).Magnitude < .001, "camera focus did not follow the current root")
    local offset = camera.CFrame.Position - focus
    local diagonal = V(1, 1, 1).Unit
    assert((offset - diagonal * 96).Magnitude < .001, "camera distance or diagonal side changed")
    assert((camera.CFrame.LookVector + diagonal).Magnitude < .001, "camera heading or tilt changed")
    assert(camera.CameraType == enum.CameraType.Scriptable, "controller did not take over the current camera")
end

local function assertProjection(camera, writes, expected, fov)
    assert(camera.FieldOfViewMode == enum.FieldOfViewMode.Vertical)
    assert(camera.OrthographicMode == enum.OrthographicMode.Diagonal and camera.OrthographicSize == 64)
    assert(writes.ProjectionType == 1 and camera.ProjectionType == expected, "projection request or fallback mismatch")
    assert(math.abs(camera.FieldOfView - fov) < .001, "wrong perspective field of view")
end

local viewport = V2(800, 600)
local tabletFov = math.deg(2 * math.atan(29.4 / 192))
local camera, writes = newCamera(viewport, "accept")
workspace.CurrentCamera = camera
render()
assertView(camera, V(0, 0, 0))
assertProjection(camera, writes, enum.ProjectionType.Orthographic, tabletFov)

local slots = place.Workspace.SixFarmGraybox.Plaza.Slots
for i = 0, 5 do
    local anchor = slots["Slot-" .. i]:GetAttribute("GroundAnchor")
    local original = {PrimaryPart = {Position = anchor + V(0, 3, 0)}}
    player.Character = original
    render()
    assertView(camera, anchor)

    local walked = anchor + V(5, 7, -4)
    original.PrimaryPart.Position = walked
    render()
    assertView(camera, walked)

    player.Character = nil
    original.PrimaryPart.Position = V(900, 500, 900)
    render()
    assertView(camera, walked)

    local replacement = {}
    player.Character = replacement
    render()
    assertView(camera, walked)
    replacement.PrimaryPart = {Position = anchor + V(0, 6, 0)}
    render()
    assertView(camera, anchor)
    print(("PASS Slot-%d camera follows arrival and replacement roots, holds through gaps and ignores outgoing roots"):format(i))
end
assert(writes.FieldOfView == 1 and writes.ProjectionType == 1 and bindCount == 1, "steady-state configuration or binding repeated")

workspace.CurrentCamera = nil
local frames = writes.CFrame
render()
assert(writes.CFrame == frames, "wrote to an inactive camera")

local fallback, fallbackWrites = newCamera(viewport, "reject")
workspace.CurrentCamera = fallback
render()
assertView(fallback, player.Character.PrimaryPart.Position)
assertProjection(fallback, fallbackWrites, enum.ProjectionType.Perspective, tabletFov)
fallback.ViewportSize = V2(1600, 900)
render()
local wideFov = math.deg(2 * math.atan((49 + 10 * (16/9 - 4/3)) * 9 / math.sqrt(16^2 + 9^2) / 192))
assertProjection(fallback, fallbackWrites, enum.ProjectionType.Perspective, wideFov)
assert(fallbackWrites.FieldOfView == 2, "viewport resize did not reconfigure once")
assert(writes.CFrame == frames, "camera replacement kept writing to the old camera")

local ignored, ignoredWrites = newCamera(viewport, "ignore")
workspace.CurrentCamera = ignored
render()
assertView(ignored, player.Character.PrimaryPart.Position)
assertProjection(ignored, ignoredWrites, enum.ProjectionType.Perspective, tabletFov)
print("PASS modeled orthographic request, rejected and ignored perspective fallback, camera replacement and aspect changes")

teardown()
local previous = ignored.CFrame
player.Character.PrimaryPart.Position += V(30, 0, 40)
render()
assert(bindCount == 1 and unbindCount == 1 and not next(bindings) and ignored.CFrame == previous,
    "render work survived LocalScript teardown")
print("PASS one binding at camera priority + 1 and one teardown unbind")
