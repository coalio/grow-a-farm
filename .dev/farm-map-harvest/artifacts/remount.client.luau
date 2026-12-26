-- Studio Client. Simulate streamed tag removal and return, keeping authoritative state.
local root=workspace.Farm.Crops
local soil,pad=root.Soil,root.Delivery
local stored=pad.WheatStored.TextLabel.Text
local function count()
    return #workspace.wheatStored:GetChildren()
end
local n=count()
assert(n>0)
for cycle=1,3 do
    soil.Parent=nil
    pad.Parent=nil
    task.wait(.2)
    local cleared=not workspace:FindFirstChild("RipeWheat") and count()==0
    soil.Parent=root
    pad.Parent=root
    task.wait(.6)
    assert(cleared)
    assert(pad.WheatStored.TextLabel.Text==stored and count()==n)
    assert(#workspace.RipeWheat:GetChildren()>0)
end
return "PASS 3 detach/return cycles, stored "..stored
