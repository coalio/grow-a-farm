-- Studio Client at spawn before the first harvest.
local player = game.Players.LocalPlayer
local key = "FarmStockV1_wheat"
local deadline = os.clock() + 10
repeat task.wait(0.1) until (player.PlayerGui:GetAttribute(key) and workspace:FindFirstChild("wheatStored")) or os.clock() >= deadline
assert(player.PlayerGui:GetAttribute(key) == "0,0,0,snapshot")
local label = workspace.Farm.Crops.Delivery:WaitForChild("Stored",5).TextLabel
assert(player.PlayerGui:GetAttribute("AssignedFieldId") == "Crops")
assert(label.Visible and label.Text == "0" and #workspace.wheatStored:GetChildren() == 0 and #workspace.wheatCarried:GetChildren() == 0)
assert(not workspace:FindFirstChild("hoe") and not workspace:FindFirstChild("Sheaf"))
assert(not game.Lighting.GlobalShadows,"native shadows must be disabled")
local shadow=workspace:WaitForChild("FootShadow",5)
assert(shadow and shadow.Transparency<1 and not shadow.CastShadow,"missing custom shadow")
assert(shadow.Anchored and not shadow.CanCollide and not shadow.CanTouch and not shadow.CanQuery)
for _,part in workspace:GetChildren() do
    assert(part==shadow or part.Name~="FootShadow","duplicate custom shadow")
end
for _,audio in game.SoundService.HarvestAudio:GetChildren() do assert(not audio.IsPlaying) end
local camera=workspace.CurrentCamera
local crops=workspace.Farm.Crops
local root=player.Character.HumanoidRootPart
assert(root.CFrame.LookVector:Dot(-Vector3.xAxis)>0.99,"spawn not facing gate")
for _,target in {Vector3.new(-18,0,0),crops.Delivery.Position} do
    local _,visible=camera:WorldToViewportPoint(target)
    assert(visible,"gate or deposit out of view")
end
local plants=0
for _,patch in workspace.Plants_Crops:GetChildren() do
    for _,plant in patch:GetChildren() do
        assert(plant.Straw.CFrame.LookVector:Dot(-Vector3.zAxis)>0.9999,"twisted wheat row")
        plants+=1
    end
end
assert(plants>0 and plants<=144,"expected compact field")
return "PASS empty join, no transient effects"
