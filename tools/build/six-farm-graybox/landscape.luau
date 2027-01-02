local p = require("./parts")

return function(root, trees)
    local forest = p.add(root,"Folder","Forest")
    local chunks = {}
    for i, t in trees do
        local x,z,radius,height = table.unpack(t)
        local key = math.floor(x/125) .. "," .. math.floor(z/125)
        if not chunks[key] then
            chunks[key] = p.add(forest,"Model",key)
        end
        local grade = math.max(0,(math.abs(x)-482-radius)/6,(math.abs(z)-594-radius)/6)
        p.disk(chunks[key],"Tree-"..i,x,grade+height/2,z,radius,height,"tree",true)
    end
    local perimeter = p.add(root,"Folder","Perimeter")
    for _, s in {-1,1} do
        local xSide = p.add(perimeter,"Folder",if s<0 then "West" else "East")
        local zSide = p.add(perimeter,"Folder",if s<0 then "North" else "South")
        for j=0,9 do
            -- Ten independent segments per side. X walls extend at both corners.
            p.box(xSide,"Stop-"..j,s*501,9,-614+(j+.5)*122.8,2,12,122.8,"tree",true)
            p.box(zSide,"Stop-"..j,-500+(j+.5)*100,9,s*613,100,12,2,"tree",true)
        end
    end
end
