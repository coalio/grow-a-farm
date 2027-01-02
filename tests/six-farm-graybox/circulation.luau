local plots = require("./plots")
local r = require("@lune/roblox")
local V = r.Vector3.new

local function walk(probe, a, b, widths, name, heightAt, step)
    local ahead = (b - a).Unit
    local right = V(-ahead.Z, 0, ahead.X)
    local length = (b - a).Magnitude
    local count = math.max(1, math.ceil(length / (step or 3)))
    for j = 0, count do
        for _, offset in widths do
            local here = a:Lerp(b, j/count) + right * offset
            probe(here.X, here.Z, if heightAt then heightAt(here) else 0, name)
        end
    end
end

local function publicWalks(probe)
    -- Every slot and both signed arms connect without a vehicle or parcel shortcut.
    for j = 0, 179 do
        local theta = j*math.pi/90
        for _, radius in {12.66,16,19.34} do
            probe(radius*math.cos(theta),radius*math.sin(theta),0,"fountain ring")
        end
    end
    for _, s in {-1,1} do
        local arm = {V(s*16,0,0),V(s*52,0,0),V(s*64,0,s*12),V(s*97.5,0,s*12)}
        for i = 2, #arm do
            walk(probe,arm[i-1],arm[i],{-3.34,0,3.34},"plaza exit")
        end
    end
    for id, g in plots.gates do
        local function at(right, inward)
            return plots.position(g,right,inward)
        end
        walk(probe,at(0,-47),at(0,30),{-2.85,0,2.85},"gate approach " .. id)
        walk(probe,at(-39.5,145),at(0,145),{-3.45,0,3.45},"F strip " .. id,nil,.5)
        for _, rr in {-8.98,8.98} do
            probe(at(rr,0).X,at(rr,0).Z,0,"18-stud gate mouth " .. id)
        end
        for _, right in {-3.37,0,3.37} do
            for _, inward in {-38,-19} do
                local a,b = at(right,inward-3.35),at(right,inward+3.35)
                walk(probe,a,b,{0},"gate waiting square")
            end
        end
    end
end

local function routeLoops(probe)
    -- Independently construct the signed survey from its analytic tangent
    -- centres. The width probes sit inside the nominal edges by 0.16 studs.
    local function roadGrade(which, here)
        local nearest = math.huge
        if math.abs(here.X) < 7 and math.abs(here.Z) > 460 then
            nearest = math.abs(here.X)
        elseif which == "C" then
            for _, g in plots.gates do
                local center = g[2] - math.sign(g[2])*28.5
                if math.abs(here.X-center) < 5 then
                    nearest = math.min(nearest,math.abs(here.Z-g[3]))
                end
            end
        end
        return -math.clamp((nearest-3.5)/12,0,.25)
    end
    local clearance = {}
    for _, spec in {
        {"C",96,36,0,9}, {"I",96,36,-18.5,7},
        {"T",411.5,76,0,10}, {"O",411.5,76,19,7},
    } do
        local key,b,R,h,w = table.unpack(spec)
        local x, corner = b+h,R+h
        local function height(p)
            return if key == "C" or key == "T" then roadGrade(key,p) else 0
        end
        local widths = {-w/2 + .16,0,w/2 - .16}
        for _, s in {-1,1} do
            local function at(X,Z)
                return V(s*X,0,s*Z)
            end
            local function line(X,Z,U,W)
                local a,b=at(X,Z),at(U,W)
                walk(probe,a,b,widths,key,height)
                table.insert(clearance,{w/2,function(p)
                    local t=math.clamp((p-a):Dot(b-a)/(b-a):Dot(b-a),0,1)
                    return (p-a:Lerp(b,t)).Magnitude
                end})
            end
            local function arc(cx,cz,radius,start,finish)
                local midpoint=(start+finish)/2
                table.insert(clearance,{w/2,function(p)
                    local x,z=s*p.X-cx,s*p.Z-cz
                    local theta=math.atan2(z,x)-midpoint
                    theta=math.clamp(midpoint+math.atan2(math.sin(theta),math.cos(theta)),
                        math.min(start,finish),math.max(start,finish))
                    return (p-at(cx+radius*math.cos(theta),cz+radius*math.sin(theta))).Magnitude
                end})
                local steps = math.ceil(math.abs(finish-start) * radius / 2)
                for k = 0,steps do
                    local theta = start + (finish-start)*k/steps
                    for _, offset in widths do
                        local point = at(cx+(radius+offset)*math.cos(theta),cz+(radius+offset)*math.sin(theta))
                        probe(point.X,point.Z,height(point),key .. " tangent arc")
                    end
                end
            end
            local theta = math.acos(.8)
            line(x,-468,x,-180)
            arc(b+50,-180,50-h,math.pi,math.pi-theta)
            arc(b-30,-120,50+h,-theta,0)
            line(x+20,-120,x+20,144)
            arc(b-30,144,50+h,0,theta)
            arc(b+50,204,50-h,math.pi+theta,math.pi)
            line(x,204,x,468)
            arc(b-R,468,corner,0,math.pi/2)
            arc(b-R,-468,corner,-math.pi/2,0)
            line(-(b-R),468+corner,b-R,468+corner)
        end
    end
    return clearance
end

local function linksAndForest(world, probe, clearance)
    local controls = world:FindFirstChild("Circulation")
    assert(controls, "missing N/S link and loop controls")
    for _, data in {{"N",-1},{"S",1}} do
        local name,s = table.unpack(data)
        local link = controls[name]
        assert(link:GetAttribute("Width") == 7)
        for _, entry in {{"C",504,s*12,s*17,9},{ "T",544,-s*12,-s*17,10 }} do
            local key,z,bar,hold,w = table.unpack(entry)
            local stop = link[key .. "-YieldBar"]
            assert((stop.CFrame.Position-V(bar,-.235,s*z)).Magnitude < .001)
            assert(stop.Size.Z == w and math.abs(stop.Size.X-1.4) < .001 and not stop.CanCollide)
            assert((link[key .. "-Hold"].CFrame.Position-V(hold,-.23,s*z)).Magnitude < .001)
            local expected = if key == "C" then 4 else 5
            for j=1,expected do
                local stripe = link[key .. "-Zebra-" .. j]
                assert(stripe and not stripe.CanCollide and stripe.Size.X==7)
            end
        end
        walk(probe,V(0,0,s*485.5),V(0,0,s*563),{-3.38,0,3.38},name .. " link",nil,.5)
        for _, data2 in {{494,4},{524,6},{554,4}} do
            local z,half=table.unpack(data2)
            for _, x in {-half+.08,half-.08} do
                walk(probe,V(x,0,s*(z-half+.08)),V(x,0,s*(z+half-.08)),{0},name.." refuge")
            end
        end
    end
    local forest = world:FindFirstChild("Forest")
    assert(forest and #forest:GetDescendants() > 200, "missing forest clearance edge")
    for _, part in forest:GetDescendants() do
        if part:IsA("BasePart") then
            assert(part.Shape==r.Enum.PartType.Cylinder and part.CanCollide)
            assert(part.Size.X >= 12 and part.Size.X <= 18 and part.Size.Y >= 8 and part.Size.Y <= 12)
            local position = part.CFrame.Position
            local radius = part.Size.Y/2
            local centre = V(position.X,0,position.Z)
            for _, band in clearance do
                assert(band[2](centre)+.001 >= band[1]+6+radius,"forest too close to a loop or sidewalk")
            end
            for _, s in {-1,1} do
                for _, control in {V(0,0,504*s),V(0,0,544*s),V(17*s,0,504*s),V(-17*s,0,544*s)} do
                    assert((centre-control).Magnitude+.001>=18+radius,"forest in link sight clearance")
                end
            end
            for _, g in plots.gates do
                local centre = plots.position(g,0,130)
                local gap = (V(position.X,0,position.Z)-centre).Magnitude
                assert(gap + .002 >= 148+radius,"forest in glade buffer")
            end
        end
    end
    local edge = world:FindFirstChild("Perimeter")
    assert(edge and #edge:GetDescendants() >= 32, "missing perimeter stops")
    for _, data in {{true,-500},{true,500},{false,-612},{false,612}} do
        local fixedX,edgeAt = table.unpack(data)
        for _, lane in {-499,-251,0,251,499} do
            if fixedX then
                probe(edgeAt + math.sign(edgeAt)*.01,lane,15,"perimeter X")
            else
                probe(lane,edgeAt+math.sign(edgeAt)*.01,15,"perimeter Z")
            end
        end
    end
end

return function(world)
    local probe = require("./physical")(world)
    publicWalks(probe)
    linksAndForest(world,probe,routeLoops(probe))
end
