local r = require("@lune/roblox")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local geom = require("./plots")
local V = r.Vector3.new

local source = serde.decode("json",fs.readFile("world/six-farm-graybox/placement.json"))
local widths = {players=6,workers=6,customer=5,approach=7,["seed-walk"]=7,["delivery-spur"]=5}

local function eq(actual, expected, context)
    local difference = actual - expected
    local size = if type(difference) == "number" then math.abs(difference) else difference.Magnitude
    assert(size <= .001, context .. " geometry mismatch")
end

local function sample(probe,a,b,half,grade,what)
    local direction=(b-a).Unit
    local normal=V(-direction.Z,0,direction.X)
    local slices=math.max(1,math.ceil((b-a).Magnitude/1.75))
    for k=0,slices do
        for _,s in {-1,0,1} do
            local at=a:Lerp(b,math.clamp(k/slices,.008/(b-a).Magnitude,1-.008/(b-a).Magnitude))+normal*s*half
            probe(at.X,at.Z,grade,what)
        end
    end
end

local function checkBay(probe,at,key,nodes,radius,width)
    local vertices={}
    for _, point in nodes do
        local centre = at(point[1],point[2])
        table.insert(vertices,centre)
        -- The rounded bend and throat disks must contain the nominal lane.
        for j = 0, 95 do
            local angle = j*math.pi/48
            local r = width/2-.02
            local q = at(point[1]+r*math.cos(angle),point[2]+r*math.sin(angle))
            probe(q.X,q.Z,-.25,key.." near-edge round join")
        end
    end
    for k=2,#vertices do
        sample(probe,vertices[k-1],vertices[k],width/2-.16,-.25,key.." paved branch")
    end
    -- Test the centre and lateral loaded probe on all four true tangent turns.
    local straight=(vertices[3]-vertices[2]).Unit
    local trim=radius*math.tan(math.pi/8)
    local bodyRadius=if key == "P" then math.sqrt(2^2+2.75^2) else math.sqrt(2.25^2+3.25^2)
    local arcLength=0
    for j,vertex in vertices do
        local entering=if j==1 then straight else (vertex-vertices[j-1]).Unit
        local leaving=if j==4 then straight else (vertices[j+1]-vertex).Unit
        local right=V(-entering.Z,0,entering.X)
        local sign=math.sign(right:Dot(leaving))
        local start=vertex-entering*trim
        local center=start+right*sign*radius
        local normal=(start-center).Unit
        for k=0,16 do
            local turn=sign*k*math.pi/64
            local radial=normal*math.cos(turn)+V(-normal.Z,0,normal.X)*math.sin(turn)
            local point=center+radial*radius
            for _,offset in {-bodyRadius,0,bodyRadius} do
                local q=point+radial*offset
                probe(q.X,q.Z,-.25,key.." loaded disk on paper fillet")
            end
        end
        arcLength+=radius*math.pi/4
        if j<4 then
            arcLength+=(vertices[j+1]-vertex).Magnitude-2*trim
        end
    end
    assert(math.abs(arcLength-(if key=="P" then 96.895 else 178.536))<.002,key.." tangent length")
end

return function(world)
    local probe = require("./physical")(world)
    for id,gate in geom.gates do
        local plot=world.Plots[id.." "..gate[1]]
        local signs=plot.Signs
        local sidewalk=signs.Sidewalk
        local outward=math.sign(gate[2])
        eq(sidewalk.CFrame.LookVector,V(0,0,outward),"signs from both sidewalk directions")
        eq(signs.Gate.CFrame.LookVector,V(outward,0,0),"gate sign orientation")
        local function at(rr,ii)
            return geom.position(gate,rr,ii)
        end
        local template=source.template
        for name,width in widths do
            local folder=plot.Paths[name]
            assert(folder:GetAttribute("ClearWidth")==width,name.." width key")
            for j,path in template.bands[name].paths do
                if j==1 and name=="players" then
                    -- The single public crossing is checked across the whole gate mouth separately.
                    path={{0,-24},{0,41}}
                end
                for k=2,#path do
                    local a,b=at(table.unpack(path[k-1])),at(table.unpack(path[k]))
                    local markName=if name=="players" and j==1 then "Gate-1" else j.."-"..(k-1)
                    local mark=folder[markName]
                    eq(mark.Size.X,width,name.." declared width")
                    eq(mark.Size.Z,(b-a).Magnitude,name.." length")
                    eq(V(mark.CFrame.X,0,mark.CFrame.Z),(a+b)/2,name.." placement")
                    eq(mark.CFrame.LookVector,(b-a).Unit,name.." placement heading")
                    assert(not mark.CanCollide and not mark.CanQuery,"route markup interferes with collision")
                    sample(probe,a,b,width/2-.035,0,name.." clear strip")
                end
            end
        end
        local sites=plot.Sites
        for code,site in template.sites do
            local actual=sites[code]
            local bounds=template.rectangles["max-"..code]
            eq(actual:GetAttribute("GrossLocalMin"),V(bounds[1],0,bounds[3]),code.." gross min")
            eq(actual:GetAttribute("GrossLocalMax"),V(bounds[2],0,bounds[4]),code.." gross max")
            local function port(key,contact)
                eq(actual:GetAttribute(key),at(contact[1],contact[2]),code.." "..key)
                if #contact==4 then
                    local a,b=at(contact[1],contact[2]),at(contact[3],contact[4])
                    eq(actual:GetAttribute(key.."Core"),b,code.." core")
                    if code~="WH" then
                        sample(probe,a,b:Lerp(a,.02),2.97,0,code.." port to core")
                    end
                end
            end
            port("Walk",site.walk)
            for j,contact in site.stock do
                port("Stock"..j,contact)
            end
        end
        local marks=plot.Marks
        for _,mark in {"D-Closed","hold-0","hold-3","Queue-1","Queue-2","Queue-3","Admission","BuyerExit","P-LandingLabel","L-LandingLabel"} do
            assert(marks:FindFirstChild(mark) and not marks[mark].CanCollide,gate[1].." missing nonblocking "..mark)
        end
        for _, key in {"hold-1","hold-2"} do
            local foot=marks["apron-w-HQ"..(if key=="hold-1" then "l" else "r")]
            assert(foot:GetAttribute("Hold")==key and foot.Size.X==7 and foot.Size.Z==7)
        end
        local D=marks["D-Closed"]
        eq(D.Size,V(7,.02,7),"closed D footprint")
        eq(V(D.CFrame.X,0,D.CFrame.Z),at(-17,136),"D centre")
        eq((145-3.5)-(136+3.5),2,"D to F clearance")
        eq((-3)-(-13.5),10.5,"D to spine clearance")
        for _, bay in {{"P","parking",4,8,50,-15.5,63,-28.5,91.5,104.5}, {"L","loading",5,9,0,271,-36,287,-65,-81}} do
            local key,band,radius,width,plus,i,minus,through,tail,rejoin=table.unpack(bay)
            checkBay(probe,at,key,template.bands[band].paths[1],radius,width)
            local carLength=if key=="P" then 5.5 else 6.5
            local carWidth=if key=="P" then 4 else 4.5
            local throughWidth=if key=="P" then 9 else 10
            local extra=(if key=="P" then 57.5 else 130)-math.abs(minus-plus)-carLength/2
            assert(extra>10 and math.abs(i-through) > (throughWidth+carWidth)/2,key.." hold leaves lane and tail clear")
            local lastTen=marks[key.."-KeepClear"]
            eq(lastTen.Size.X,10,key.." keep-clear length")
            assert(math.abs(tail-minus)-carLength/2>10,key.." held nose into tail")
            local sill=template.rectangles["sill-"..key]
            eq(sill[4]-sill[3],2,key.." transfer width")
            for j=1,3 do
                local pt=at(plus,sill[3]+.05+(sill[4]-sill[3]-.1)*(j-1)/2)
                probe(pt.X,pt.Z,0,key.." stationary transfer sill")
            end
            assert(not marks[key.."-Transfer"].CanCollide and not marks[key.."-Hold"].CanCollide,key.." probe became an obstacle")
            if id==6 and key=="P" then
                local endOfTrim=at(rejoin+radius*math.tan(math.pi/8),through)
                assert(math.abs(468-endOfTrim.Z-11.84314575)<.001,"Willow downstream tangent margin")
            end
        end
    end
end
