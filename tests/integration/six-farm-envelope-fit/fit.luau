local V = require("@lune/roblox").Vector2.new
local G = require("./geometry")
local routes = require("./routes")
local occupancy = require("./occupancy")
local physical = require("../../six-farm-graybox/physical")

local tiers = {"opening", "first-core", "full"}

local function conflict(plot, protected, obstacle)
    if G.overlap(protected, obstacle) then
        return plot.model.Name .. " " .. protected.name .. " intersects " .. G.describe(plot, obstacle)
            .. " against " .. G.describe(plot, protected)
    end
    return nil
end

local function clear(plot, protected, obstacle)
    local finding = conflict(plot, protected, obstacle)
    assert(not finding, finding)
end

local function dimensions(shape, expected, context)
    for j, bound in G.bounds(shape) do
        assert(math.abs(bound - expected[j]) < G.epsilon, context .. " actual bounds " .. table.concat(G.bounds(shape), ","))
    end
end

local function fences(plot, template, f, obstacles)
    -- Run before contract dimensions so the mutation reports a band strike,
    -- even though its serialized cap bounds also differ from the signed plan.
    for _, obstacle in obstacles do
        clear(plot, f, obstacle)
    end
    local caps = {}
    for _, part in plot.model.Fences:GetChildren() do
        assert(part.CanCollide and part.CanQuery and not part.CanTouch, part.Name .. " physical proxy properties")
        local shape = G.part(plot, part)
        if part.Name == "GatePost" then
            table.insert(caps, shape)
        end
    end
    table.sort(caps, function(a,b)
        return a.center.X < b.center.X
    end)
    assert(#caps == 2, plot.model.Name .. " requires two G posts")
    dimensions(caps[1], {-11,-9,-1,1}, "G left")
    dimensions(caps[2], {9,11,-1,1}, "G right")
    for _, cap in caps do
        assert(math.abs(cap.low) < G.epsilon and math.abs(cap.high-4) < G.epsilon, "G post height")
    end
    local field = template.rails["field-rail"]
    local lower, upper, stockGap
    local findings, measured, shifted = {}, {}, {}
    local seedBoundary = G.part(plot, plot.seed, 3)
    seedBoundary.name = "36x36 starter boundary"
    for j, point in field do
        local r, i = table.unpack(point)
        local cap = G.part(plot, plot.model.Fences["FieldPost-" .. j])
        dimensions(cap, {r-.34,r+.34,i-.34,i+.34}, cap.name)
        assert(math.abs(cap.low) < G.epsilon and math.abs(cap.high-3) < G.epsilon, cap.name .. " height")
        local finding = conflict(plot, seedBoundary, cap)
        measured[cap.name] = true
        if finding then
            local hit = G.rect({math.max(cap.min.X,seedBoundary.min.X), math.min(cap.max.X,seedBoundary.max.X),
                math.max(cap.min.Y,seedBoundary.min.Y), math.min(cap.max.Y,seedBoundary.max.Y)}, "intrusion", 3)
            table.insert(findings, finding .. "; " .. G.describe(plot, hit))
        end
        -- Check a correction counterfactual without editing the scene or pins.
        -- Only the r coordinate changes, so the signed F cap i-gap is preserved.
        local shift = if r < -39.5 then -.05 else .05
        local candidate = G.rect({cap.min.X+shift,cap.max.X+shift,cap.min.Y,cap.max.Y}, cap.name .. "-offset", cap.high, cap.low)
        clear(plot, seedBoundary, candidate)
        local collar = G.part(plot, plot.collar)
        assert(candidate.min.X > collar.min.X and candidate.max.X < collar.max.X
            and candidate.min.Y > collar.min.Y and candidate.max.Y < collar.max.Y, "candidate cap exceeds collar")
        assert(r > candidate.min.X and r < candidate.max.X, "candidate cap disconnects from rail ends")
        table.insert(shifted, candidate)
        if j == 1 then
            upper = cap.min.Y
        elseif j == #field then
            lower = cap.max.Y
        end
        if j < #field then
            local a, b = V(r,i), V(table.unpack(field[j+1]))
            local reference = G.strip(a, b, .3, "rail")
            local railLevels = {}
            for _, part in plot.model.Fences:GetChildren() do
                if part.Name == "FieldRail-" .. j then
                    local rail = G.part(plot, part)
                    dimensions(rail, G.bounds(reference), rail.name)
                    local y = part.CFrame.Y
                    local level = if y < 1 then 1 else 2
                    assert(not railLevels[level], rail.name .. " duplicate vertical rail")
                    railLevels[level] = true
                    clear(plot, seedBoundary, rail)
                    if j == 4 then
                        stockGap = rail.min.Y - plot:localPoint(plot.model.Marks.SeedStockStop.CFrame.Position).Z
                    end
                    assert(math.min(math.abs(y-.68),math.abs(y-1.82)) < G.epsilon
                        and math.abs((rail.high-rail.low)-.44) < G.epsilon, rail.name .. " section")
                end
            end
            assert(railLevels[1] and railLevels[2], "two rail heights per section")
        end
    end
    assert(math.abs((upper-lower)-7.32) < G.epsilon and lower < f.min.Y and upper > f.max.Y, "F cap gap")
    assert(math.abs(stockGap-.55) < G.epsilon, "S stock stop to rail")
    return {gap = upper-lower, lower = f.min.Y-lower, upper = upper-f.max.Y, stockGap = stockGap, findings = findings, measured = measured, shifted = shifted}
end

local function terrainSamples(plot, probe, shape)
    local samples = 0
    local function check(point)
        local world = plot:world(point.X, point.Y)
        probe(world.X, world.Z, 0, plot.model.Name .. " " .. shape.name)
        samples += 1
    end
    if shape.radius then
        check(shape.center)
        for rr = 1, math.ceil(shape.radius) do
            local radius = shape.radius * rr/math.ceil(shape.radius)
            local samplesInRing = math.ceil(2*math.pi*radius)
            for j = 1, samplesInRing do
                local theta = 2*math.pi*j/samplesInRing
                check(shape.center + V(math.cos(theta),math.sin(theta))*radius)
            end
        end
    else
        local a, b, _, d = table.unpack(shape.vertices)
        local across, forward = b-a, d-a
        local nr, ni = math.ceil(across.Magnitude), math.ceil(forward.Magnitude)
        for r = 0, nr do
            for i = 0, ni do
                check(a + across*(r/nr) + forward*(i/ni))
            end
        end
    end
    return samples
end

local function verifyReturns(plot, access, doors, tier)
    local result = {}
    for _, graph in {"player", "worker"} do
        local edges = access.graphs[graph]
        local start = if graph == "player" then V(0,0) else V(0,260)
        local stops, active = {}, 0
        local function roundTrip(name, at, state)
            assert(routes.reachable(edges,start,at) and routes.reachable(edges,at,start),
                plot.model.Name .. " " .. tier .. " no " .. graph .. " return to " .. name)
            table.insert(stops, name .. "=" .. state)
            active += if state == "active" then 1 else 0
        end
        for _, stop in doors[graph] do
            roundTrip(stop.name, stop.at, stop.state)
        end
        if graph == "player" then
            roundTrip("WH-SeedCenter", G.point(plot:localPoint(plot.seed.CFrame.Position)), "active")
            roundTrip("P-Landing", V(50,-6), "active")
        end
        result[graph] = ("%d/%d [%s]"):format(active, #stops, table.concat(stops,", "))
    end
    local customer = access.paths.customer
    local entry, exit = customer[1].a, customer[#customer].b
    assert(routes.reachable(access.graphs.player,V(50,-6),entry), "P cannot reach customer entry")
    assert(routes.reachable(access.graphs.player,exit,V(0,0)) and routes.reachable(access.graphs.player,exit,V(50,-6)),
        "customer exit cannot return without queue")
    assert((customer[2].b-V(72,28.5)).Magnitude < G.epsilon and (doors.customer[1].at-V(72,32)).Magnitude < G.epsilon,
        "queue does not meet Q's interaction apron")
    return result
end

return function(root, template)
    local terrain = assert(root:FindFirstChild("Terrain"), "missing serialized grade")
    local probe = physical(terrain)
    local immutable = {}
    for _, child in root:GetChildren() do
        if child ~= terrain and child ~= root.Plots then
            for _, part in child:GetDescendants() do
                if part:IsA("BasePart") and part.CanCollide then
                    table.insert(immutable, part)
                end
            end
        end
    end
    return function(plot)
        local access = routes.read(plot, template)
        local external, sceneSolids = {}, {}
        local replaced = {}
        for _, code in {"HQ", "ST"} do
            local site = plot.model.Sites[code]
            local part = assert(site:FindFirstChild(template.sites[code].name))
            local volume = G.part(plot, part)
            dimensions(volume, template.rectangles["core-" .. code], code .. " actual core proxy")
            local height = if code == "HQ" then 18 else 8
            assert(part.CanCollide and part.CanQuery and math.abs(volume.low) < G.epsilon
                and math.abs(volume.high-height) < G.epsilon, code .. " actual core height")
            replaced[part] = true
        end
        for _, part in immutable do
            table.insert(external, G.part(plot, part))
        end
        for _, part in root.Plots:GetDescendants() do
            if part:IsA("BasePart") and part.CanCollide and not replaced[part] then
                local shape = G.part(plot, part)
                shape.ownFence = part.Parent == plot.model.Fences
                table.insert(external, shape)
            end
        end
        local f = access.paths.approach[1].shape
        local fence = fences(plot, template, f, external)
        for _, protect in access.covered do
            assert(not G.overlap(protect, access.closed, true), plot.model.Name .. " " .. protect.name .. " touches closed D")
            for _, obstacle in external do
                clear(plot, protect, obstacle)
            end
            for _, candidate in fence.shifted do
                clear(plot, protect, candidate)
            end
        end

        local contacts = {}
        for name, shape in access.marks do
            if name:match("^apron%-[pw]%-") or name == "apron-customer" then
                table.insert(contacts, shape)
            end
        end
        table.sort(contacts, function(a,b)
            return a.name < b.name
        end)
        for j, shape in contacts do
            for k = j+1, #contacts do
                clear(plot, shape, contacts[k])
            end
        end

        local grade = 0
        for _, protect in access.covered do
            grade += terrainSamples(plot, probe, protect)
        end
        local seedWalk = access.paths["seed-walk"][1].shape
        print(("%s G=18.000 F=%.3f shoulders=%.3f/%.3f S-stop-to-rail=%.3f baseGradeSamples=%d"):format(
            plot.model.Name, fence.gap, fence.lower, fence.upper, fence.stockGap, grade))
        for _, finding in fence.findings do
            print("BLOCKED " .. finding)
        end

        for tier, name in tiers do
            -- A separate graph each tier keeps earlier access extensions from
            -- supplying a path through a full envelope.
            local scenario = table.clone(access)
            scenario.graphs = {player = table.clone(access.graphs.player), worker = table.clone(access.graphs.worker)}
            local solids = occupancy.solids(plot, template, tier, seedWalk)
            local doors, connectors = occupancy.contacts(plot, scenario, tier)
            local coreGrade = 0
            for _, strip in connectors do
                assert(not G.overlap(strip, access.closed, true), strip.name .. " enters closed D")
                for _, obstacle in external do
                    clear(plot, strip, obstacle)
                end
                if tier == 2 then
                    coreGrade += terrainSamples(plot, probe, strip)
                end
            end
            for j, solid in solids do
                for k = j+1, #solids do
                    clear(plot, solid, solids[k])
                end
                for _, obstacle in external do
                    local measuredAtSeed = solid.name:match("^WH%-SeedCover%-") and obstacle.ownFence and fence.measured[obstacle.name]
                    if not measuredAtSeed then
                        clear(plot, solid, obstacle)
                    end
                end
                for _, candidate in fence.shifted do
                    clear(plot, solid, candidate)
                end
                for _, protect in access.covered do
                    clear(plot, protect, solid)
                end
                for _, strip in connectors do
                    clear(plot, strip, solid)
                end
                local at = plot:world(solid.center.X,solid.center.Y)
                probe(at.X,at.Z,0,plot.model.Name .. " " .. solid.name .. " floor")
            end
            local result = verifyReturns(plot, scenario, doors, name)
            print(("ACCESS %s %s solids=%d core-strips=%d player=%s worker=%s Q=active starter-cap-overlaps=%d additional-core-grade=%d"):format(
                plot.model.Name, name, #solids, #connectors, result.player, result.worker, #fence.findings, coreGrade))
            if tier == 3 then
                sceneSolids = solids
            end
        end
        print("COUNTERFACTUAL " .. plot.model.Name .. " +-.05 r cap offset clears seed, bands and occupied volumes in all tiers")
        return {solids = sceneSolids, contacts = contacts, findings = fence.findings}
    end
end
