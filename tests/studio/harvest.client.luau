-- Studio Client. Begin at spawn. Checks the owner projection, visual stack,
-- tool sweeps and center view. Run again after respawn to test restoration.
local player = game.Players.LocalPlayer
local c = player.Character
local h = c.Humanoid
local camera = workspace.CurrentCamera
local key = "FarmStockV1_wheat"
local frames, swings, flights, last, delta = {}, 0, 0, nil, 0
local baseline = tonumber((player.PlayerGui:GetAttribute(key) or "0,0,0"):split(",")[3])
local connection = game:GetService("RunService").PreRender:Connect(function(dt)
    table.insert(frames, dt * 1000)
    local hoe = workspace:FindFirstChild("hoe")
    if hoe then
        if not last then swings += 1 end
        local tip = h.RootPart.CFrame:PointToObjectSpace(hoe.Blade.Position)
        if last then delta = math.max(delta, (tip-last).Magnitude) end
        last = tip
    else
        last = nil
    end
    if workspace:FindFirstChild("Sheaf") then flights += 1 end
end)
local soil = workspace.Farm.Crops.Soil
h:MoveTo(soil.Position)
local reached = h.MoveToFinished:Wait()
connection:Disconnect()
assert(reached, "center not reached")
task.wait(0.8)
local values = player.PlayerGui:GetAttribute(key):split(",")
local carried = tonumber(values[2])
assert(tonumber(values[3]) == baseline and carried > 18)
assert(#workspace.wheatCarried:GetChildren() == 18)
local badge = workspace.wheatCarried:FindFirstChild("Carried",true)
assert(badge and tonumber(badge.TextLabel.Text)==carried)
assert(swings > 0 and delta > 0 and flights > 0)
for _,bundle in workspace.wheatCarried:GetChildren() do
    assert(bundle.Bundle.CFrame.RightVector:Dot(h.RootPart.CFrame.RightVector)>0.9999,"twisted carried wheat")
end
local _,visible = camera:WorldToViewportPoint(soil.Position)
assert(visible and (h.RootPart.Position-soil.Position).Magnitude<5,"center not in view")
table.sort(frames)
local render = game:GetService("SceneAnalysisService"):GetTriangleCompositionAsync()
return game.HttpService:JSONEncode({quality=tostring(settings().Rendering.QualityLevel),frames=#frames,carried=carried,swings=swings,flightFrames=flights,viewport=tostring(camera.ViewportSize),ms={frames[math.ceil(#frames*.5)],frames[math.ceil(#frames*.95)],frames[math.ceil(#frames*.99)]},render=render,patches=#workspace.Plants_Crops:GetChildren()})
