local player=game.Players.LocalPlayer
local h=player.Character.Humanoid
local key="FarmStockV1_wheat"
local function stock()
    local fields=player.PlayerGui:GetAttribute(key):split(",")
    return tonumber(fields[2]),tonumber(fields[3])
end
local before,old=stock()
local last, frames=before,0
local c=game:GetService('RunService').PreRender:Connect(function()
    local carried=stock()
    last=math.max(last,carried)
    if carried==0 and workspace:FindFirstChild("Sheaf") then frames+=1 end
end)
local pad=workspace.Farm.Crops.Delivery
h:MoveTo(Vector3.new(pad.Position.X,0,0))
local exited=h.MoveToFinished:Wait()
task.wait(0.5)
local load,stored=stock()
local aligned=workspace.wheatCarried:GetPivot().RightVector:Dot(h.RootPart.CFrame.RightVector)
h:MoveTo(pad.Position)
local reached=h.MoveToFinished:Wait()
task.wait(1)
c:Disconnect()
assert(exited and load>=before and stored==old,"exit must not auto-deposit")
assert(aligned>0.9999,"load failed to follow turn")
local after,total=stock()
assert(reached and after==0 and before>0 and last+old==total)
assert(tonumber(workspace.Farm.Crops.Delivery.WheatStored.TextLabel.Text)==total)
assert(#workspace.wheatCarried:GetChildren()==0 and #workspace.wheatStored:GetChildren()==18)
assert(frames>0)
return game.HttpService:JSONEncode({old=old,deposited=last,new=total,transferFrames=frames})
