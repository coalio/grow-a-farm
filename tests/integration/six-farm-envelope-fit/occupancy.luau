local roblox = require("@lune/roblox")
local V, V3 = roblox.Vector2.new, roblox.Vector3.new
local G = require("./geometry")

-- COA-30 dimension-0101-1329 §B in studs, including the maximum swept height.
local heights = {
    HQ = {18,18,26}, ST = {8,8,11}, MI = {0,20,32}, BA = {0,12,20}, WH = {5,5,6},
    LV = {0,9,16}, DA = {0,11,17}, OR = {0,12,19}, WS = {0,13,21},
}

local function cutAll(rectangles, cut)
    local result = {}
    for _, rectangle in rectangles do
        for _, remainder in G.subtract(rectangle, cut) do
            table.insert(result, remainder)
        end
    end
    return result
end

local function contains(bounds, inner)
    return inner[1] >= bounds[1]-G.epsilon and inner[2] <= bounds[2]+G.epsilon
        and inner[3] >= bounds[3]-G.epsilon and inner[4] <= bounds[4]+G.epsilon
end

local function seedBounds(plot)
    return G.bounds(G.part(plot, plot.seed))
end

local function solids(plot, template, tier, seedWalk)
    local occupied = {}
    local function add(bounds, label, height, site)
        local solid = G.rect(bounds, label, height)
        solid.site = site.code
        table.insert(occupied, solid)
    end
    for _, site in plot.sites do
        local height = heights[site.code][tier]
        assert(contains(site.gross, site.core), site.key .. " core exceeds gross reservation")
        if site.code == "WH" then
            local seed = seedBounds(plot)
            local collar = G.bounds(G.part(plot, plot.collar))
            assert(contains(site.gross, collar), site.key .. " collar exceeds gross reservation")
            -- Keep the marked strip and a width-matched end pocket for standing at
            -- its centre. Planted zones model bounded crop cover for the overlay.
            local strip = G.bounds(seedWalk)
            local half = (strip[4]-strip[3])/2
            for j, bounds in G.subtract(seed, {strip[1]-half,strip[2],strip[3],strip[4]}) do
                add(bounds, "WH-SeedCover-" .. j, height, site)
            end
            if tier == 3 then
                local expanding = {site.gross}
                for _, cut in {template.rectangles.notch, template.rectangles.throat, template.rectangles["stock-cut"], collar} do
                    expanding = cutAll(expanding, cut)
                end
                for j, bounds in expanding do
                    add(bounds, "WH-Expansion-" .. j, height, site)
                end
            end
        elseif height > 0 then
            add(if tier == 3 then site.gross else site.core, site.code .. "-Envelope", height, site)
        end
    end
    return occupied
end

local function face(at, bounds, tag)
    local r0, r1, i0, i1 = table.unpack(bounds)
    local edge, span
    for _, candidate in {
        {at.X-r0, V(1,0), at.Y-i0, i1-at.Y}, {at.X-r1, V(-1,0), at.Y-i0, i1-at.Y},
        {at.Y-i0, V(0,1), at.X-r0, r1-at.X}, {at.Y-i1, V(0,-1), at.X-r0, r1-at.X},
    } do
        if math.abs(candidate[1]) < G.epsilon then
            assert(edge == nil, tag .. " door centered on corner")
            edge, span = candidate[2], math.min(candidate[3], candidate[4])
        end
    end
    assert(edge and span >= 3-G.epsilon, tag .. " missing 6-stud flush face")
    return edge
end

local function matchesBox(actual, a, b, width, tag)
    local planned = G.strip(a, b, width, tag)
    local bounds = G.bounds(planned)
    for j, actualBound in G.bounds(actual) do
        assert(math.abs(bounds[j] - actualBound) < G.epsilon, tag .. " wrong apron/strip bounds")
    end
end

local function contacts(plot, access, tier)
    local doors, connectors = {player = {}, worker = {}, customer = {}}, {}
    local function register(site, graph, name, port, apronName, axis, special)
        local outer = G.point(port.point)
        local inner = if port.core then G.point(port.core) else outer
        local tag = site.code .. "-" .. name
        local shape = assert(access.marks[apronName], tag .. " missing interaction box")
        local inward = axis or face(outer, site.gross, tag)
        matchesBox(shape, outer, outer-inward*7, 7, tag)
        if not special then
            local coreInward = face(inner, site.core, tag .. "-Core")
            assert((coreInward-inward).Magnitude < G.epsilon, tag .. " misoriented core face")
        end
        local destination = outer
        if (inner-outer).Magnitude > G.epsilon and not special then
            assert(((inner-outer).Unit-inward).Magnitude < G.epsilon, tag .. " offset core door")
            local mark = site.model[name .. "-Access-1"]
            assert(not mark.CanCollide and not mark.CanTouch and not mark.CanQuery, tag .. " blocked core strip marking")
            local strip = G.part(plot, mark, 10)
            matchesBox(strip, outer, inner, 6, tag)
            strip.name = tag .. "-CoreAccess"
            if tier < 3 then
                table.insert(connectors, strip)
                if heights[site.code][tier] > 0 then
                    table.insert(access.graphs[graph], {a = outer, b = inner})
                    destination = inner
                end
            end
        end
        local state = if heights[site.code][tier] == 0 then "reserved" else "active"
        table.insert(doors[graph], {name = tag, at = destination, state = state, apron = shape})
    end
    for _, site in plot.sites do
        local code, ports = site.code, site.ports
        register(site, "player", "Walk", ports.Walk, "apron-p-" .. code, if code == "WH" then V(-1,0) else nil, code == "WH")
        if code == "WH" then
            register(site, "worker", "Stock1", ports.Stock1, "apron-w-seed", V(0,1), true)
            register(site, "worker", "Stock2", ports.Stock2, "apron-w-WH", nil, true)
            if tier < 3 then
                doors.worker[#doors.worker].state = "reserved"
            end
        elseif code == "HQ" then
            register(site, "worker", "Stock1", ports.Stock1, "apron-w-HQl")
            register(site, "worker", "Stock2", ports.Stock2, "apron-w-HQr")
        else
            register(site, "worker", "Stock1", ports.Stock1, "apron-w-" .. code)
        end
        if code == "ST" then
            register(site, "customer", "Customer", {point = V3(72,0,32)}, "apron-customer")
        end
    end
    return doors, connectors
end

return {solids = solids, contacts = contacts}
