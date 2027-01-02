local p = require("./parts")
local V, cf = p.V, p.cf

local siteOrder = {"HQ", "ST", "MI", "BA", "WH", "LV", "DA", "OR", "WS"}

local function sortedKeys(map)
    local keys = {}
    for key in map do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local function driveGuide(parent, name, point, path, radius, betweenStops, exitArrow)
    local world = {}
    for _, at in path do
        table.insert(world, point(at[1], at[2], -.226))
    end
    local marks = {}
    local trim = radius * math.tan(math.pi / 8)
    local straight = (world[3] - world[2]).Unit
    local entry = (world[2] - world[1]).Unit
    table.insert(marks, world[1] - straight * trim)
    for k, bend in world do
        local a = if k == 1 then straight else (bend - world[k - 1]).Unit
        local b = if k == #world then straight else (world[k + 1] - bend).Unit
        local start = bend - a * trim
        local side = V(-a.Z, 0, a.X)
        local turn = math.sign(side:Dot(b))
        local center = start + side * (radius * turn)
        local radial = start - center
        for j = 0, 4 do
            local angle = turn * j * math.pi / 16
            table.insert(marks, center + radial * math.cos(angle) + V(-radial.Z, 0, radial.X) * math.sin(angle))
        end
    end
    local last = world[#world] + straight * trim
    if (marks[#marks] - last).Magnitude > .001 then
        table.insert(marks, last)
    end
    for i = 2, #marks do
        local a,b = marks[i-1],marks[i]
        if (a-b).Magnitude > .001 then
            if (a-b).Magnitude <= 4 then
                p.line(parent, name .. "-Guide", a, b, .22, .012, "white", false)
            else
                local heading = (b-a).Unit
                if heading:Dot(straight) > .999 then
                    p.arrow(parent, name .. "-StraightDirection", betweenStops, heading, 2.7, "white")
                elseif heading:Dot(entry) > .999 then
                    p.arrow(parent, name .. "-EntryDirection", (a+b)/2, heading, 2.7, "white")
                else
                    p.arrow(parent, name .. "-ExitDirection", exitArrow or (a+b)/2, heading, 2.7, "white")
                end
            end
        end
    end
end

local function yieldTriangle(parent, key, center, ahead)
    local lateral = V(-ahead.Z,0,ahead.X)
    local tip = center + ahead * 1.25
    local back = center - ahead * 1.0
    local points = {tip, back + lateral, back - lateral, tip}
    for j = 1, 3 do
        p.line(parent, key .. "-" .. j, points[j], points[j+1], .24, .016, "gold", false)
    end
end

local function buildPlot(parent, survey, template)
    local id, s = survey.id, survey.sign
    local name = id .. " " .. survey.name
    local model = p.add(parent, "Model", name)
    local gate = V(survey.gate[1], 0, survey.gate[2])
    local frame = cf.fromMatrix(gate, V(0, 0, s), V(0, 1, 0), V(-s, 0, 0))
    model:SetAttribute("PlotId", id)
    model:SetAttribute("PlotFrame", frame)
    local function point(r, i, y)
        return frame:PointToWorldSpace(V(r, y or 0, -i))
    end
    local function localBox(group, label, r, i, y, width, depth, height, color, collide)
        return p.block(group, label, frame * cf.new(r, y, -i), V(width, height, depth), color, collide)
    end
    local function rectangle(group, label, region, y, color, collide, height)
        local r0,r1,i0,i1 = table.unpack(region)
        return localBox(group, label, (r0+r1)/2, (i0+i1)/2, y, r1-r0, i1-i0, height or .02, color, collide)
    end

    local marks = p.add(model, "Folder", "Marks")
    local lanes = p.add(model, "Folder", "Paths")
    local queueStations = {7.5,14.5,21.5}
    local function stripePath(group, name, path, width, y, color)
        for k = 2, #path do
            local a,b = path[k-1],path[k]
            p.line(group, name .. "-" .. (k-1), point(a[1], a[2], y), point(b[1], b[2], y), width, .02, color, false)
            if k < #path then
                local hit = point(b[1], b[2], y)
                p.disk(group, name .. "-Turn-" .. (k-1), hit.X, y, hit.Z, width/2, .019, color, false)
            end
        end
    end
    for _, role in {"players", "workers", "customer", "approach", "seed-walk", "delivery-spur"} do
        local band = template.bands[role]
        local group = p.add(lanes, "Folder", role)
        group:SetAttribute("ClearWidth", band.width)
        local color = if role == "workers" then "work" elseif role == "customer" then "queue"
            elseif role == "delivery-spur" then "closed" else "route"
        local y = if role == "approach" or role == "seed-walk" then .036 elseif role == "workers" then .021 else .03
        for j, path in band.paths do
            if role == "players" and j == 1 then
                stripePath(group, "Crossing-near", {{0,-47},{0,-33}}, band.width, y, color)
                stripePath(group, "Gate", {{0,-24},{0,41}}, band.width, y, color)
            else
                stripePath(group, tostring(j), path, band.width, y, color)
            end
        end
        if role == "customer" then
            local path = band.paths[1]
            for j = 2, #path do
                local a,b = path[j-1],path[j]
                local start, finish = point(a[1],a[2],.055), point(b[1],b[2],.055)
                local center = if j == 3 then point(a[1], (queueStations[1]+queueStations[2])/2, .055) else (start+finish)/2
                p.arrow(group, "QueueDirection-" .. j, center, (finish-start).Unit, 1.7, "ink")
            end
        end
    end
    for _, key in sortedKeys(template.rectangles) do
        if key:match("^apron%-[pw]%-") or key == "apron-customer" or key:match("^player%-pass") or key:match("^worker%-pass") then
            local color = if key:match("worker") or key:match("^apron%-w") then "work" else "route"
            rectangle(marks, key, template.rectangles[key], .017, color, false)
        elseif key == "hold-0" or key == "hold-3" or key == "spill" then
            rectangle(marks, key, template.rectangles[key], .041, if key == "spill" then "queue" else "gold", false)
        end
    end
    for _, key in {"hold-1", "hold-2"} do
        -- Inner hold is the actual HQ apron, so it has one physical marking.
        local suffix = if key == "hold-1" then "l" else "r"
        marks["apron-w-HQ" .. suffix]:SetAttribute("Hold", key)
    end
    for _, hand in {-1,1} do
        localBox(marks, "WorkerYield", hand*32.5, 59, .048, .55, 6, .02, "white", false)
        localBox(marks, "WorkerYield", hand*39.5, 59, .048, .55, 6, .02, "white", false)
    end
    for queueIndex, station in queueStations do
        localBox(marks, "Queue-" .. queueIndex, 72, station, .055, 3.6, .55, .02, "white", false)
    end
    localBox(marks, "Admission", 57, 2, .055, .65, 4.2, .02, "white", false)
    localBox(marks, "BuyerExit", 50, 10, .048, 2, 2, .02, "white", false)
    -- Keep the exclusion label visible where the delivery spur ends inside it.
    local closed = rectangle(marks, "D-Closed", template.rectangles.pad, .052, "closed", false)
    p.label(closed, p.face.Top, "D CLOSED")

    local sites = p.add(model, "Folder", "Sites")
    for _, code in siteOrder do
        local spec = template.sites[code]
        local site = p.add(sites, "Model", code)
        site:SetAttribute("SiteKey", id .. ":" .. code)
        local function endpoint(property, at, role)
            site:SetAttribute(property, point(at[1], at[2]))
            if #at == 4 then
                site:SetAttribute(property .. "Core", point(at[3], at[4]))
                if code ~= "WH" then
                    stripePath(site, property .. "-Access", {{at[1],at[2]},{at[3],at[4]}}, 6, .02,
                        if role == "work" then "work" else "route")
                end
            end
        end
        endpoint("Walk", spec.walk, "route")
        for j, port in spec.stock do
            endpoint("Stock" .. j, port, "work")
        end
        local gross, core = template.rectangles["max-"..code], template.rectangles["core-"..code]
        site:SetAttribute("GrossLocalMin", V(gross[1],0,gross[3]))
        site:SetAttribute("GrossLocalMax", V(gross[2],0,gross[4]))
        local height = if code == "HQ" then 18 elseif code == "ST" then 8 else 0
        if height > 0 then
            local block = rectangle(site, spec.name, core, height / 2, "wood", true, height)
            p.label(block, p.face.Back, spec.name:upper())
        elseif code == "WH" then
            rectangle(site, "UnplantedCollar", {-58.5,-20.5,126,164}, .0075, "stone", false, .015)
            rectangle(site, "Seed", core, .02, "soil", false)
        else
            local plate = rectangle(site, "ReservedCore", core, .018, "reserve", false)
            p.label(plate, p.face.Top, spec.name:upper())
        end
    end

    local fence = p.add(model, "Folder", "Fences")
    for _, r in {-10,10} do
        localBox(fence, "GatePost", r, 0, 2, 2, 2, 4, "wood", true)
    end
    for _, side in {"fence-left","fence-right"} do
        local path = template.rails[side]
        for j = 2, #path do
            local a,b = path[j-1],path[j]
            p.line(fence, side .. "-" .. (j-1), point(a[1],a[2],1.5), point(b[1],b[2],1.5), .5, 3, "wood", true)
        end
    end
    local rail = template.rails["field-rail"]
    for j, at in rail do
        -- Clear the seed edge with the caps while keeping the surveyed rails centered.
        local capOffset = if j == 3 or j == 4 then -.05 else .05
        localBox(fence, "FieldPost-" .. j, at[1] + capOffset, at[2], 1.5, .68, .68, 3, "wood", true)
        if j < #rail then
            local b = rail[j+1]
            for _, y in {.68,1.82} do
                p.line(fence, "FieldRail-" .. j, point(at[1],at[2],y), point(b[1],b[2],y), .3, .44, "wood", true)
            end
        end
    end
    -- The survey terminates the S stock route outside the rail.
    localBox(marks, "SeedStockStop", -39.5, 126, .038, 6, .45, .02, "white", false)
    for j, i in {-31.5,-29.5,-27.5,-25.5} do
        localBox(marks, "Zebra-" .. j, 0, i, .015, 6, 1.04, .02, "white", false)
    end
    localBox(marks, "GateYieldBar", -10, -28.5, -.235, 1.4, 9, .02, "white", false)
    localBox(marks, "GateVehicleHold", -14.5, -28.5, -.23, 5.5, 4, .02, "gold", false)
    for _, stop in {
        {"P", 50, 63, -15.5, 5.5, 4, 99.5, -23.5, 1, "parking", 4, 95, -19},
        {"L", 0, -36, 271, 6.5, 4.5, -76, 282, -1, "loading", 5},
    } do
        local key, plus, minus, i, length, wide, rYield, iYield, direction, band, radius, rExit, iExit = table.unpack(stop)
        local pad = localBox(marks, key .. "-Transfer", plus, i, -.23, length, wide, .02, "ink", false)
        p.label(pad, p.face.Top, "+")
        pad = localBox(marks, key .. "-Hold", minus, i, -.23, length, wide, .02, "ink", false)
        p.label(pad, p.face.Top, "−")
        local clear = template.rectangles["clear-" .. key]
        local center, length = (clear[1]+clear[2])/2, clear[2]-clear[1]
        localBox(marks, key .. "-KeepClear", center, clear[3]+.2, -.235, length, .24, .014, "gold", false)
        localBox(marks, key .. "-KeepClearOtherEdge", center, clear[4]-.2, -.235, length, .24, .014, "gold", false)
        for _, side in {clear[1]+.12,clear[2]-.12} do
            localBox(marks, key .. "-KeepClearEnd", side, i, -.235, .24, clear[4]-clear[3]-.4, .014, "gold", false)
        end
        local y = point(rYield, iYield, -.228)
        local exit = point(rYield + direction, iYield - direction, -.228)
        yieldTriangle(marks, key .. "-MergeYield", y, (exit-y).Unit)
        local apron = localBox(marks, key .. "-LandingLabel", plus, if key == "P" then -6 else 260,
            .052, if key == "P" then 6 else 8, 2.8, .02, "ink", false)
        p.label(apron, p.face.Top, if key == "P" then "P  PARK" else "L  LOAD")
        local betweenStops = point((plus+minus)/2, i, -.226)
        local exitArrow = if rExit then point(rExit, iExit, -.226) else nil
        driveGuide(marks, key, point, template.bands[band].paths[1], radius, betweenStops, exitArrow)
    end

    local signs = p.add(model, "Folder", "Signs")
    -- Sit above the three-stud rail, to the right of the four-stud post.
    local board = localBox(signs, "Gate", 13.8, 0, 4.6, 5.2, .42, 3.2, "ink", false)
    p.label(board, p.face.Back, name:upper()).Name = "GateOutward"
    p.label(board, p.face.Front, name:upper() .. "\nFOUNTAIN").Name = "Reverse"
    board.GateOutward.Name = "Face"
    local position = point(8.6,-41.75,2.55)
    board = p.block(signs, "Sidewalk", cf.lookAt(position, position + frame.RightVector), V(3.2, 3.1, .4), "ink", false)
    p.label(board, p.face.Front, name:upper() .. "\nCROSS →")
    p.label(board, p.face.Back, name:upper() .. "\n← CROSS")
end

return function(root, data)
    local plots = p.add(root, "Folder", "Plots")
    for _, survey in data.plots do
        buildPlot(plots, survey, data.template)
    end
end
