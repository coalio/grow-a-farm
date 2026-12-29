-- Studio Server. Exercise isolated instances of the compiled domain and service.
local modules = game.ServerScriptService.TS
local CropField = require(modules.domain.farming["crop-field"]).CropField
local FarmTool = require(modules.domain.tools["farm-tool"]).FarmTool
local Session = require(modules.services.farming["harvest-session"]).HarvestSession
local contract = require(game.ReplicatedStorage.TS.contracts.harvest)
local field = require(game.ReplicatedStorage.TS.definitions.layout).fields[1]
local n = field.columns * field.rows
local function read(value) return contract.readStock(value,n) end
local checks = 0
local function check(ok, message)
    checks+=1
    assert(ok,message)
end
local ledger=require(modules.domain.inventory["item-stock"]).ItemStock.new("wheat")
for _,amount in {0,-1,1.5,math.huge,0/0} do check(not ledger:collect(amount),"invalid amount") end
check(ledger:snapshot().revision==0,"unchanged stock")
local counts=ledger:collect(100000)
check(counts.carried==100000 and counts.cells==nil and counts.action==nil,"quantity only")
check(ledger:deposit().stored==100000,"uncapped transfer")
local initial=Session.new(CropField.new(field)):snapshot()
check(contract.encodeStock(initial)=="0,0,0,snapshot","cold join")
check(read("0,0,0,snapshot").revision==0,"initial revision")
check(not read("0,1,0,harvest"),"no change at revision zero")
check(not read("0,0,0,snapshot,1"),"snapshot cannot have cells")
local bed=CropField.new(field)
local center=Vector3.new(field.x,0,field.z)
local first=bed:reap(field.x,field.z,5.5,1)
check(#first>1,"area hit")
local hit={}
for _,index in first do hit[index]=true end
for i=0,n-1 do
    local p=bed.grid:position(i)
    check((hit[i]==true)==((p-center).Magnitude<=5.5),"wrong cell "..i)
end
check(#bed:reap(field.x,field.z,5.5,1)==0,"duplicate claim")
local regrown=0
bed:regrow(20.999,function() regrown+=1 end)
check(regrown==0,"early regrowth")
bed:regrow(21,function() regrown+=1 end)
check(regrown==#first,"late regrowth")
check(#bed:reap(field.x,field.z,5.5,21)==#first,"regrowth")
local corner=bed.grid:position(0)
check(#bed:reap(corner.X,corner.Z,field.spacing,22)==3,"inclusive boundary")
local plot=CropField.new(field)
local a,b=Session.new(plot),Session.new(plot)
local f=Session.new(plot,FarmTool.new("test", "incompatible", 3, 0.65))
local pad=Vector3.new(field.storage.x,2,field.storage.z)
local path=Vector3.new(pad.X,2,0)
local pos=Vector3.new(-19,2,0)
check(not a:sample(pos,0),"instant teleport")
check(not a:sample(Vector3.new(0/0,2,0),0.1),"NaN")
check(not a:sample(Vector3.new(-19,99,0),0.1),"altitude")
for _,owner in {a,b,f} do
    check(not owner:sample(Vector3.new(-7,2,0),1),"spawn approach")
    check(not owner:sample(path,1.5),"path before gate")
end
check(not f:sample(pos,2),"tool purpose")
local change=a:sample(pos,2)
check(change and change.carried>0,"collection")
check(not a:sample(Vector3.new(-22,2,0),2.1),"cooldown")
check(not b:sample(pos,2),"shared plot contention")
for _,owner in {a,b} do
    check(not owner:sample(path,2.6),"gate exit must not deposit")
    check(not owner:sample(path+Vector3.new(0,0,3.5),3),"path edge must not deposit")
end
check(not b:sample(pad,3.5),"other bag")
check(a:snapshot().carried==change.carried,"path retains crop")
a:respawn()
check(not a:sample(pad,4),"delay instant deposit after respawn")
check(not a:sample(path+Vector3.new(0,0,3.5),4.5),"off pad after respawn")
local stored=a:sample(pad,4.9)
check(stored.carried==0 and stored.stored==change.carried,"respawn and deposit")
check(not a:sample(pad,5),"double deposit")
local encoded=contract.encodeStock(change)
local copy=read(encoded)
check(copy and copy.carried==change.carried and #copy.cells==#change.cells,"stock contract")
check(copy.action=="harvest","harvest action")
check(read(contract.encodeStock(stored)).action=="deposit","deposit action")
check(read("3,1,4,harvest").action=="harvest","harvest without visual origins")
check(read("1,1,0,harvest,"..(n-1)),"last valid cell")
for _,bad in {false,{},1,"1,2","1,-1,3,harvest","0,0.2,1,harvest","1,nan,1,harvest","1,1,1,harvest,"..n,
              "1,0,4","1,4,0,unknown","1,0,4,deposit,9",string.rep("1",257)} do
    check(read(bad)==nil,"invalid stock")
end
return game.HttpService:JSONEncode({assertions=checks,centerCut=#first})
