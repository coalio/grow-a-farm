local p = require("./parts")
local V, cf = p.V, p.cf

local function labelBoard(parent, name, center, normal, width, height, thickness, first, second)
    local board = p.block(parent, name, cf.lookAt(center, center + normal), V(width,height,thickness), "ink", false)
    p.label(board, p.face.Front, first)
    p.label(board, p.face.Back, second)
end

local function plaza(town)
    for _, s in {-1,1} do
        local word = if s < 0 then "EVENT" else "MARKET"
        local pad = p.box(town, word, 0, .012, s*32, 24, .02, 12, "stone", false)
        pad.Color = p.color.work
        p.label(pad, p.face.Top, word)
        local text = if s < 0 then "NEWS" else "RANKS"
        local board = p.box(town, text, s*29, 3, -14, 10, 6, 2, "ink", true)
        p.label(board, p.face.Back, text)
        p.box(town, "Planter", s*29, .75, 9.25, 8, 1.5, 2.5, "edge", true)
        for _, n in {-1,1} do
            p.disk(town, "SmallTree", s*23, 4, n*24, 2.7, 8, "tree", true)
            p.disk(town, "LampMarker", s*37, 4, n*9, .65, 8, "wood", true)
        end
        local names = if s < 0 then "N  1  BIRCH\n2  BRAMBLE\nS  3  PINE" else "N  4  ASPEN\n5  STONE\nS  6  WILLOW"
        labelBoard(town, if s < 0 then "WestArm" else "EastArm", V(s*39,2.5,5.6), V(0,0,-1),
            4,5,1.2,names,names)
    end
end

local function link(parent,name,s)
    local section = p.add(parent, "Model", name)
    section:SetAttribute("Width", 7)
    for _, item in {{"C",504,s,9,4,5.5,4},{"T",544,-s,10,5,6.5,4.5}} do
        local key,z,dir,width,stripes,length,body = table.unpack(item)
        p.box(section,key.."-YieldBar",dir*12,-.235,s*z,1.4,.02,width,"white",false)
        p.box(section,key.."-Hold",dir*17,-.23,s*z,length,.02,body,"gold",false)
        for j=1,stripes do
            p.box(section,key.."-Zebra-"..j,0,.015,s*z + (2*j-stripes-1),7,.02,if key == "C" then 1.04 else 1.08,"white",false)
        end
    end
    local pad = p.box(section,"RefugeMark",0,.016,s*524,4,.02,4,"ink",false)
    p.label(pad,p.face.Top,"WAIT")
    for _, x in {-1,1} do
        for _, direction in {-1,1} do
            p.arrow(section,"InnerWalk",V(x*20+direction*1.55,.018,s*485.5),V(direction,0,0),2.5,"ink")
            p.arrow(section,"OuterWalk",V(x*20+direction*1.55,.018,s*563),V(direction,0,0),2.5,"ink")
        end
    end
end

local function routeMarkers(controls)
    for _, s in {-1,1} do
        -- Place advance direction signs beside the arm before the crossing sightlines.
        local center = V(s*76,2.3,s*17.7)
        local first = if s < 0 then "↑ 1 BIRCH\n2 BRAMBLE\n↓ 3 PINE" else "↑ 4 ASPEN\n5 STONE\n↓ 6 WILLOW"
        -- Read from the arm. North maps to left when walking east.
        local front = if s < 0 then "← 3 PINE\n2 BRAMBLE ↑\n1 BIRCH →"
            else "← 4 ASPEN\n5 STONE ↑\n6 WILLOW →"
        labelBoard(controls, (if s < 0 then "West" else "East") .. "Fork", center, V(-s,0,0),3.8,4.6,.4,front,first)
        for _, n in {-1,1} do
            local z = if n < 0 then -103 else 103
            local fromMiddle = V(0,0,n)
            local point = V(s*90,2,s*12+z)
            labelBoard(controls, "FountainWay", point, fromMiddle, 4.8,3,.45, "FOUNTAIN\nSTRAIGHT", "FARM GATES")
        end
        for _, data in {
            {"C",96,235,s},{"C",96,-230,s},{"C",116,81,s},{"C",116,-91,s},
            {"T",411.5,415,-s},{"T",411.5,-415,-s},{"T",431.5,126,-s},{"T",431.5,-126,-s},
        } do
            local key,x,z,direction=table.unpack(data)
            local at=V(s*x,-.227,s*z)
            p.arrow(controls,key.."-OneWay",at,V(0,0,direction),3.3,"white")
        end
        p.arrow(controls,"C-Return",V(42,-.227,s*504),V(-s,0,0),3.4,"white")
        p.arrow(controls,"T-Return",V(104,-.227,s*544),V(s,0,0),3.4,"white")
        p.arrow(controls,"T-Return",V(-104,-.227,s*544),V(s,0,0),3.4,"white")
    end
end

return function(root,town)
    plaza(town)
    local controls = p.add(root,"Folder","Circulation")
    link(controls,"N",-1)
    link(controls,"S",1)
    routeMarkers(controls)
end
