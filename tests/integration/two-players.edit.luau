local s=Instance.new("Script")
s.Name="FarmTestServer"
s.Source=[=[local players = game.Players
local tests = game:GetService("StudioTestService")
local key = "FarmStockV1_wheat"
local check = Instance.new("RemoteEvent")
check.Name = "FarmTestReply"
check.Parent = game.ReplicatedStorage
local replies = {}
check.OnServerEvent:Connect(function(p, result)
    replies[p] = result
end)
local function run()
    local timeout=os.clock()+35
    repeat task.wait(0.1) until #players:GetPlayers()==2 or os.clock()>=timeout
    local both=players:GetPlayers()
    assert(#both==2,"expected two clients")
    local a,b=both[1],both[2]
    repeat task.wait(0.1) until (a.Character and b.Character and a.Character.PrimaryPart and b.Character.PrimaryPart) or os.clock()>=timeout
    repeat task.wait(0.1) until (replies[a] and replies[b]) or os.clock()>=timeout
    assert(replies[a]=="0,0,0,snapshot" and replies[b]=="0,0,0,snapshot","cold join snapshots")
    table.clear(replies)
    a.Character:PivotTo(CFrame.new(-26,3,-6))
    b.Character:PivotTo(CFrame.new(-46,3,6))
    repeat task.wait(0.1) until (replies[a] and replies[b]) or os.clock()>=timeout
    local n=0
    for k in workspace.Farm.Crops.Soil:GetAttributes() do if k:match("^Cut") then n+=1 end end
    local sum=0
    for _,p in both do
        local data=p.PlayerGui:GetAttribute(key)
        assert(data and replies[p]==data,"owner mirror or isolation failure "..tostring(data).." vs "..tostring(replies[p]))
        sum+=tonumber(data:split(",")[2])
    end
    assert(n==sum and n>0,"crop conservation")
    return "PASS 2 owners, "..n.." unique cells"
end
local ok,result=pcall(run)
tests:EndTest(tostring(result))]=]
s.Parent=game.ServerScriptService
local c=Instance.new("LocalScript")
c.Name="FarmTestClient"
c.Source=[=[local p=game.Players.LocalPlayer
local key="FarmStockV1_wheat"
local check=game.ReplicatedStorage:WaitForChild("FarmTestReply",25)
local deadline=os.clock()+25
repeat task.wait(0.1) until p.PlayerGui:GetAttribute(key) or os.clock()>=deadline
check:FireServer(p.PlayerGui:GetAttribute(key) or "missing")
repeat task.wait(0.1) until p.PlayerGui:GetAttribute(key)~="0,0,0,snapshot" or os.clock()>=deadline
-- Wait through spawn physics settling. It can legitimately cause a
-- second swing at an adjacent cell before the avatar comes to rest.
local data=p.PlayerGui:GetAttribute(key)
local untilStable=os.clock()+1.2
while os.clock()<math.min(deadline,untilStable) do
    task.wait(0.1)
    if p.PlayerGui:GetAttribute(key)~=data then
        data=p.PlayerGui:GetAttribute(key)
        untilStable=os.clock()+1.2
    end
end
for _,other in game.Players:GetPlayers() do
    local gui=other:FindFirstChildOfClass("PlayerGui")
    if p~=other and gui and (gui:GetAttribute(key) or gui:GetAttribute("AssignedFieldId")) then data="LEAK" end
end
check:FireServer(data or "missing")]=]
c.Parent=game.StarterPlayer.StarterPlayerScripts
local ok,res=pcall(function() return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"FarmTest") end)
s:Destroy();c:Destroy()
assert(ok and string.match(tostring(res),"^PASS"), tostring(res))
return tostring(res)
