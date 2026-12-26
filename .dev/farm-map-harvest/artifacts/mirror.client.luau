-- Studio Client. Use an isolated attribute source to exercise coalescing.
local p=game.Players.LocalPlayer
local gateway=require(p.PlayerScripts.TS.network.harvest)
local source=Instance.new("Folder")
local observed={}
local function change(s)
    source:SetAttribute("FarmStockV1_wheat",s)
    task.wait()
end
change("0,0,0,snapshot")
local stop=gateway.watchStock(source,"wheat",function(stock,animate)
    table.insert(observed,stock.revision.."/"..tostring(animate))
end)
change("1,4,0,harvest,1,2,3,4")
change("2,5,0,harvest,5")
change("1,4,0,harvest,1,2,3,4")
change("2,5,0,harvest,5")
change("broken")
change("5,8,0,harvest,8")
change("6,8,0,snapshot")
change("7,0,8,deposit")
stop()
change("8,1,8,harvest,9")
source:Destroy()
local sequence=table.concat(observed,",")
assert(sequence=="0/false,1/true,2/true,5/false,6/false,7/true",sequence)
return sequence
