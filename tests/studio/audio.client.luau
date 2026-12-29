local h=game.Players.LocalPlayer.Character.Humanoid
local played={}
local conn=game.RunService.Heartbeat:Connect(function()
    for _,a in game.SoundService.HarvestAudio:GetChildren() do
        if a.IsPlaying and a.TimePosition>0 and a.Wire.Connected then played[a.Asset]=true end
    end
end)
local pad=workspace.Farm.Crops.Delivery.Position
local path=Vector3.new(pad.X,0,0)
for _,target in {path,Vector3.new(-25,0,0),path,pad} do
    h:MoveTo(target)
    assert(h.MoveToFinished:Wait())
    task.wait(.5)
end
conn:Disconnect()
assert(played["rbxassetid://9114518070"] and played["rbxassetid://9120871244"])
return game.HttpService:JSONEncode(played)
