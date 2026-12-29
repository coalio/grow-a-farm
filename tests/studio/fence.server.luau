-- Studio Server: test the actual rail collisions, approach and pad footprint.
local g=workspace.Farm.Crops
local soil,path,pad=g.Soil,g.Path,g.Delivery
local spawn=workspace.Field.Spawn
local center=soil.Position
local half=soil.Size.X/2
assert(half==18 and soil.Size.Z==soil.Size.X and center==Vector3.new(-36,0,0))
assert(spawn.CFrame.LookVector:Dot(-Vector3.xAxis)>0.9999)
assert(path.Position.Z==center.Z and path.Position.X-path.Size.X/2==center.X+half)
assert(path.Position.X+path.Size.X/2>=spawn.Size.X/2)
assert(math.abs(pad.Position.Z-center.Z)>(path.Size.Z+pad.Size.Z)/2)
assert(pad.Position.X-pad.Size.X/2>center.X+half and pad.Position.X+pad.Size.X/2<0)
local p=RaycastParams.new()
p.FilterType=Enum.RaycastFilterType.Include
p.FilterDescendantsInstances={g}
local tested=0
for _,height in {0.68,1.82} do
    local origin=center+Vector3.yAxis*height
    local function closed(offset,axis)
        local hit=workspace:Raycast(origin+offset,axis*(half+2),p)
        assert(hit and hit.Instance.CanCollide and math.abs(hit.Distance-half-0.15)<0.02)
        tested+=1
    end
    closed(Vector3.zero,-Vector3.xAxis)
    for _,sign in {-1,1} do
        closed(Vector3.zero,Vector3.zAxis*sign)
        closed(Vector3.zAxis*sign*4.1,Vector3.xAxis)
        closed(Vector3.zAxis*sign*(half-0.5),Vector3.xAxis)
    end
    for _,z in {-3.5,0,3.5} do
        assert(not workspace:Raycast(origin+Vector3.zAxis*z,Vector3.xAxis*36,p),"obstructed path")
    end
end
return "PASS "..tested.." rail hits, clear center gate, spawn and side pad"
