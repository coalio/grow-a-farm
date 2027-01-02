local roblox = require("@lune/roblox")
local V = roblox.Vector2.new
local G = require("./geometry")
local widths = {players = 6, workers = 6, approach = 7, ["seed-walk"] = 7, customer = 5, ["delivery-spur"] = 5}
local roles = {"players", "workers", "approach", "seed-walk", "customer", "delivery-spur"}
local public = {players = true, approach = true, ["seed-walk"] = true}

local function equal(a, b, context)
    assert(math.abs(a-b) < G.epsilon, context .. ": expected " .. b .. ", got " .. a)
end

local function markShape(plot, part, name)
    assert(not part.CanCollide and not part.CanTouch and not part.CanQuery, part:GetFullName() .. " interrupts access")
    local shape = G.part(plot, part, 10)
    shape.name = name
    return shape
end

local function matches(a, b, context)
    for j, bound in G.bounds(a) do
        equal(bound, G.bounds(b)[j], context)
    end
end

local function onLine(point, segment)
    local delta = segment.b - segment.a
    local offset = point - segment.a
    local length = delta.Magnitude
    local along = offset:Dot(delta.Unit)
    return along >= -G.epsilon and along <= length+G.epsilon
        and math.abs(offset:Dot(V(-delta.Y, delta.X).Unit)) < G.epsilon
end

local function cross(a, b)
    return a.X*b.Y-a.Y*b.X
end

local function joined(a, b)
    if onLine(a.a,b) or onLine(a.b,b) or onLine(b.a,a) or onLine(b.b,a) then
        return true
    end
    local da, db, offset = a.b-a.a, b.b-b.a, b.a-a.a
    local denom = cross(da,db)
    if math.abs(denom) < G.epsilon then
        return false
    end
    local t, u = cross(offset,db)/denom, cross(offset,da)/denom
    return t > 0 and t < 1 and u > 0 and u < 1
end

local function reachable(segments, source, destination)
    local seen, queue = {}, {}
    for j, segment in segments do
        if onLine(source, segment) then
            seen[j] = true
            table.insert(queue, j)
        end
    end
    local head = 1
    while head <= #queue do
        local current = segments[queue[head]]
        if onLine(destination, current) then
            return true
        end
        for j, segment in segments do
            if not seen[j] and joined(segment, current) then
                seen[j] = true
                table.insert(queue, j)
            end
        end
        head += 1
    end
    return false
end

local function read(plot, template)
    local covered, paths, marks = {}, {}, {}
    local graphs = {player = {}, worker = {}}
    local gate = G.rect({-9,9,-1,1}, "G 18-stud mouth", 10)
    table.insert(covered, gate)
    for _, role in roles do
        local folder, spec = plot.model.Paths[role], template.bands[role]
        local width = widths[role]
        equal(spec.width, width, role .. " schedule")
        equal(folder:GetAttribute("ClearWidth"), width, role .. " serialized width")
        paths[role] = {}
        for j, path in spec.paths do
            local name = tostring(j)
            if role == "players" and j == 1 then
                -- The legacy near/table legs are verified by COA-31. This graph starts at G.
                name, path = "Gate", {{0,-24},{0,41}}
            end
            for k = 2, #path do
                local a, b = V(table.unpack(path[k-1])), V(table.unpack(path[k]))
                local part = folder[name .. "-" .. (k-1)]
                local delta = b-a
                local center = G.point(plot:localPoint(part.CFrame.Position))
                local facing = G.point(plot:localPoint(part.CFrame.Position + part.CFrame.LookVector))-center
                equal((center-(a+b)/2).Magnitude, 0, role .. " strip center")
                equal((facing-delta.Unit).Magnitude, 0, role .. " strip heading")
                equal(part.Size.X, width, role .. " actual strip width")
                equal(part.Size.Z, delta.Magnitude, role .. " actual strip length")
                local label = if role == "approach" then "F 7-stud protected route" else role .. "-" .. name .. "-" .. (k-1)
                local strip = markShape(plot, part, label)
                local edge = {a = a, b = b, shape = strip, width = width}
                table.insert(paths[role], edge)
                if role ~= "delivery-spur" then
                    table.insert(covered, strip)
                end
                if public[role] then
                    if name == "Gate" then
                        edge = {a = V(0,0), b = b, shape = strip, width = width}
                    end
                    table.insert(graphs.player, edge)
                elseif role == "workers" then
                    table.insert(graphs.worker, edge)
                end
                if k < #path then
                    local turn = markShape(plot, folder[name .. "-Turn-" .. (k-1)], label .. "-round-join")
                    equal((turn.center-b).Magnitude, 0, turn.name .. " center")
                    equal(turn.radius, width/2, turn.name .. " radius")
                    table.insert(covered, turn)
                end
            end
        end
    end

    -- Add full round reservations where separate serialized polylines meet.
    -- The marks show their strips, while grade and obstruction checks verify
    -- the extra join area that a loaded body can traverse.
    for _, role in {"player", "worker"} do
        local seen = {}
        for j, edge in graphs[role] do
            for _, point in {edge.a, edge.b} do
                local radius = 0
                for k, other in graphs[role] do
                    if k ~= j and onLine(point, other) then
                        radius = math.max(radius, math.min(edge.width, other.width)/2)
                    end
                end
                local key = ("%g,%g"):format(point.X, point.Y)
                if radius > (seen[key] or 0) then
                    table.insert(covered, G.join(point, radius, role .. "-junction-" .. key))
                    seen[key] = radius
                end
            end
        end
    end
    local seed = G.point(plot:localPoint(plot.seed.CFrame.Position))
    local half = widths["seed-walk"]/2
    table.insert(covered, G.rect({seed.X-half, seed.X+half, seed.Y-half, seed.Y+half}, "WH-SeedStanding", 10))

    local names = {}
    for name in template.rectangles do
        if name:match("^apron%-") or name:match("%-pass%-") or name:match("^hold%-")
            or name == "spill" or name:match("^landing%-") then
            table.insert(names, name)
        end
    end
    table.sort(names)
    local aliases = {["hold-1"] = "apron-w-HQl", ["hold-2"] = "apron-w-HQr"}
    for _, name in names do
        local expected = G.rect(template.rectangles[name], name, 10)
        if aliases[name] then
            local marked = plot.model.Marks[aliases[name]]
            assert(marked:GetAttribute("Hold") == name, name .. " should reuse HQ interaction box")
            matches(expected, marks[aliases[name]], name)
        else
            local actual = if name == "apron-L" or name == "apron-P" or name:match("^landing%-")
                then expected else markShape(plot, plot.model.Marks[name], name)
            matches(actual, expected, name)
            marks[name] = actual
            table.insert(covered, actual)
        end
    end
    local closed = markShape(plot, plot.pad, "closed D")
    for _, role in {"players", "workers", "approach", "seed-walk", "customer"} do
        for _, edge in paths[role] do
            assert(not G.overlap(edge.shape, closed, true), plot.model.Name .. " " .. edge.shape.name .. " enters closed D")
        end
    end
    assert(G.overlap(paths["delivery-spur"][1].shape, closed), "D should remain separate on the closed spur")
    return {covered = covered, graphs = graphs, paths = paths, marks = marks, closed = closed}
end

return {read = read, reachable = reachable}
