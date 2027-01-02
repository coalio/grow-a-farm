local gates = require("./plots").gates
local V = require("@lune/roblox").Vector3.new

local function key(r,i)
    return ("%d,%d"):format(r,i)
end

local function join(graph,a,b,reversible)
    graph[a] = graph[a] or {}
    graph[b] = graph[b] or {}
    graph[a][b] = true
    if reversible then
        graph[b][a] = true
    end
end

local function segment(graph, plotFrame, a, b, reversible)
    local start, finish = plotFrame:PointToObjectSpace(a), plotFrame:PointToObjectSpace(b)
    local r0,i0 = math.round(start.X*4), math.round(-start.Z*4)
    local r1,i1 = math.round(finish.X*4), math.round(-finish.Z*4)
    local steps = math.max(math.abs(r1-r0),math.abs(i1-i0))
    assert(steps>0, "empty route segment")
    local prior = key(r0,i0)
    for j=1,steps do
        local here = key(r0+(r1-r0)*j/steps, i0+(i1-i0)*j/steps)
        join(graph,prior,here,reversible)
        prior=here
    end
end

local function add(group, frame, graph, reversible)
    for _, part in group:GetChildren() do
        if part.Name:match("^%d+%-%d+$") or part.Name=="Gate-1" or part.Name=="Crossing-near-1" then
            local center=part.CFrame.Position
            local radius=part.CFrame.LookVector * (part.Size.Z/2)
            segment(graph,frame,center-radius,center+radius,reversible)
        end
    end
end

local function reachable(graph, start, denied)
    local seen, queue = {[start] = true}, {start}
    local cursor = 1
    while cursor <= #queue do
        for node in graph[queue[cursor]] or {} do
            if not seen[node] and node~=denied then
                seen[node] = true
                table.insert(queue,node)
            end
        end
        cursor += 1
    end
    return seen
end

local function portKey(world, frame)
    local localPoint = frame:PointToObjectSpace(world)
    return key(math.round(localPoint.X*4),math.round(-localPoint.Z*4))
end

return function(world)
    for id, gate in gates do
        local plot=world.Plots[id.." "..gate[1]]
        local frame=plot:GetAttribute("PlotFrame")
        local public,workers,buyer = {},{},{}
        for _, role in {"players","approach","seed-walk"} do
            add(plot.Paths[role],frame,public,true)
        end
        local z0,z1=V(0,0,33),V(0,0,24)
        segment(public,frame,frame:PointToWorldSpace(z0),frame:PointToWorldSpace(z1),true)
        add(plot.Paths.workers,frame,workers,true)
        add(plot.Paths.customer,frame,buyer,false)

        local fountainSide=key(0,-47*4)
        local dock=key(0,260*4)
        local fromGate = reachable(public,fountainSide)
        local fromDock = reachable(workers,dock)
        for _, site in plot.Sites:GetChildren() do
            local walk = portKey(site:GetAttribute("Walk"),frame)
            assert(fromGate[walk] and reachable(public,walk)[fountainSide],"broken public return to " .. site:GetAttribute("SiteKey"))
            local i = 1
            while site:GetAttribute("Stock" .. i) do
                local stock = portKey(site:GetAttribute("Stock" .. i),frame)
                assert(fromDock[stock] and reachable(workers,stock)[dock],"broken service return to " .. site:GetAttribute("SiteKey"))
                i += 1
            end
        end
        local d,j,p = key(-17*4,136*4),key(50*4,10*4),key(50*4,-6*4)
        assert(not fromGate[d] and fromGate[j] and fromGate[p] and fromGate[key(-39.5*4,145*4)],
            "public path depends on the closed spur or bay")
        local common={}
        for node in public do
            if workers[node] then
                common[node]=true
            end
        end
        assert(common[key(-144,236)] and common[key(144,236)],"missing two Y yield joins")
        common[key(-144,236)],common[key(144,236)]=nil,nil
        assert(next(common)==nil,"unplanned public/service connection")
        local admit,q=key(57*4,2*4),key(72*4,28.5*4)
        assert(reachable(buyer,admit)[q] and reachable(buyer,admit)[j],"buyer path to Q and J")
        assert(not reachable(buyer,j)[admit],"reverse edge in one-way buyer path")
        local shared = 0
        for node in buyer do
            assert(not workers[node],"buyer/service connection")
            if public[node] then
                assert(node==admit or node==j,"unexpected buyer/public connection")
                shared += 1
            end
        end
        assert(shared==2 and reachable(public,j)[p] and reachable(public,j)[fountainSide],"buyer exit and return")
    end
end
