local r = require("@lune/roblox")
local V = r.Vector3.new

local gates = {
    {"Birch", -124.5, -342}, {"Bramble", -144.5, -12}, {"Pine", -124.5, 310},
    {"Aspen", 124.5, -318}, {"Stone", 144.5, 12}, {"Willow", 124.5, 350},
}
local siteCodes = {"HQ", "ST", "MI", "BA", "WH", "LV", "DA", "OR", "WS"}

local function position(plot, right, inward, y)
    return V(plot[2] + math.sign(plot[2]) * inward, y or 0, plot[3] + math.sign(plot[2]) * right)
end

local function child(parent, name)
    local item = parent:FindFirstChild(name)
    assert(item, "missing " .. name .. " in " .. parent:GetFullName())
    return item
end

local function close(actual, expected, key)
    assert(actual and (actual - expected).Magnitude < .001, key .. " transform or position mismatch")
end

local function extent(part, axis)
    local frame, size = part.CFrame, part.Size
    return (math.abs(frame.RightVector:Dot(axis)) * size.X
        + math.abs(frame.UpVector:Dot(axis)) * size.Y
        + math.abs(frame.LookVector:Dot(axis)) * size.Z) / 2
end

local function checkFloorLabels(plot, errors)
    local function overlapsPlan(a,b)
        local gap = a.CFrame.Position-b.CFrame.Position
        for _, axis in {a.CFrame.RightVector, a.CFrame.LookVector, b.CFrame.RightVector, b.CFrame.LookVector} do
            if math.abs(gap:Dot(axis)) >= extent(a,axis)+extent(b,axis)-.001 then
                return false
            end
        end
        return true
    end
    for _, bay in {"P","L"} do
        local chevrons = {}
        for _, mark in plot.Marks:GetChildren() do
            if mark.Name:match("^" .. bay .. "%-%a*Direction%-%d+$") then
                table.insert(chevrons,mark)
            end
        end
        assert(#chevrons==6,plot.Name .. " three " .. bay .. " chevrons")
        for j = 1, 3 do
            local yieldStroke = child(plot.Marks,bay .. "-MergeYield-" .. j)
            for _, chevron in chevrons do
                if overlapsPlan(chevron,yieldStroke) then
                    table.insert(errors,plot.Name .. " chevron overlaps " .. yieldStroke.Name)
                    break
                end
            end
        end
        for _, state in {"Transfer","Hold"} do
            local pad = child(plot.Marks,bay .. "-" .. state)
            for _, chevron in chevrons do
                if overlapsPlan(chevron,pad) then
                    table.insert(errors,plot.Name .. " chevron overlaps " .. pad.Name)
                    break
                end
            end
        end
    end
    for j = 1, 3 do
        local station = child(plot.Marks,"Queue-" .. j)
        for k = 1, 2 do
            local chevron = child(plot.Paths.customer,"QueueDirection-3-" .. k)
            if overlapsPlan(chevron,station) then
                table.insert(errors,plot.Name .. " direction chevron overlaps " .. station.Name)
                break
            end
        end
    end
    local closed = child(plot.Marks,"D-Closed")
    assert(child(child(closed,"Face"),"Text").Text=="D CLOSED",plot.Name .. " delivery exclusion label")
    local up = V(0,1,0)
    for _, spur in plot.Paths["delivery-spur"]:GetChildren() do
        if overlapsPlan(closed,spur) and closed.CFrame.Y+extent(closed,up) <= spur.CFrame.Y+extent(spur,up)+.001 then
            table.insert(errors,plot.Name .. " delivery spur obscures D CLOSED")
        end
    end
end

local function checkSignClearances(world)
    local errors, crossings = {}, {}
    local up, east, south = V(0,1,0), V(1,0,0), V(0,0,1)
    for id, gate in gates do
        local name = id .. " " .. gate[1]
        local plot = world.Plots[name]
        local frame = plot:GetAttribute("PlotFrame")
        local side, depth = frame.RightVector, frame.LookVector
        local board = plot.Signs.Gate
        local offset = board.CFrame.Position - frame.Position
        if offset:Dot(side) - extent(board,side) < 9 - .001 then
            table.insert(errors,name .. " board intrudes into the 18-stud gate mouth")
        end
        -- The gate frontage spans local inward ±1 at the posts. Projection
        -- onto r/Y checks that neither viewing face is hidden by that frontage.
        for _, fence in plot.Fences:GetChildren() do
            local fromGate = fence.CFrame.Position-frame.Position
            if fence.Transparency < 1 and math.abs(fromGate:Dot(depth)) - extent(fence,depth) <= 1.001 then
                local gap = fence.CFrame.Position-board.CFrame.Position
                local overlapsRight = math.abs(gap:Dot(side)) < extent(board,side)+extent(fence,side)-.001
                local overlapsHeight = math.abs(gap.Y) < extent(board,up)+extent(fence,up)-.001
                if overlapsRight and overlapsHeight then
                    table.insert(errors,name .. " gate label obscured by " .. fence.Name)
                end
            end
        end
        checkFloorLabels(plot,errors)
        table.insert(crossings,{name,position(gate,0,-28.5)})
    end
    for _, sign in {-1,1} do
        table.insert(crossings,{"C link",V(0,0,sign*504)})
        table.insert(crossings,{"T link",V(0,0,sign*544)})
        local name = if sign < 0 then "WestFork" else "EastFork"
        local board = child(world.Circulation,name)
        local x,z = sign*board.CFrame.X, sign*board.CFrame.Z
        if x-extent(board,east) < 64 or x+extent(board,east) > 97.5 or math.abs(z-12)-extent(board,south) < 3.5-.001 then
            table.insert(errors,name .. " must sit alongside the straight walking arm outside its seven-stud width")
        end
    end
    -- Check tall opaque boards even with collision disabled. In each crossing
    -- quadrant the protected triangle has 18-stud orthogonal legs. Distance
    -- from the crossing to the closest point of the board's plan bounds in
    -- X plus Z tests intersection with the union of these triangles.
    for _, sign in world:GetDescendants() do
        if sign:IsA("BasePart") and sign.Transparency < 1 and sign:FindFirstChildWhichIsA("SurfaceGui")
            and sign.CFrame.Y+extent(sign,up) > .5 then
            for _, crossing in crossings do
                local name, center = table.unpack(crossing)
                local gapX = math.max(0,math.abs(sign.CFrame.X-center.X)-extent(sign,east))
                local gapZ = math.max(0,math.abs(sign.CFrame.Z-center.Z)-extent(sign,south))
                if gapX+gapZ < 18-.001 then
                    table.insert(errors,sign.Name .. " obstructs 18-stud sight triangle at " .. name)
                end
            end
        end
    end
    for _, message in errors do
        print("Sign clearance: " .. message)
    end
    assert(#errors==0,table.concat(errors,"; "))
end

local function check(world)
    local plots = child(world, "Plots")
    assert(#plots:GetChildren() == 6, "plot key count")
    for id, gate in gates do
        local name = id .. " " .. gate[1]
        local plot = child(plots, name)
        local frame = plot:GetAttribute("PlotFrame")
        local sign = math.sign(gate[2])
        assert(plot:GetAttribute("PlotId") == id and typeof(frame) == "CFrame", name .. " plot key")
        close(frame.Position, position(gate, 0, 0), name)
        close(frame.RightVector, V(0, 0, sign), name .. " right")
        close(frame.UpVector, V(0, 1, 0), name .. " up")
        close(frame.LookVector, V(sign, 0, 0), name .. " inward")
        close(frame.RightVector:Cross(frame.UpVector), -frame.LookVector, name .. " determinant")
        local signs = child(plot, "Signs")
        local gateSign = child(signs, "Gate")
        local text = name:upper()
        assert(child(child(gateSign,"Face"),"Text").Text == text and
            child(child(gateSign,"Reverse"),"Text").Text:find("FOUNTAIN", 1, true), name .. " gate faces")
        local approach = child(signs, "Sidewalk")
        for _, face in {"Face", "Reverse"} do
            local label = child(child(approach, face), "Text")
            assert(label.Text:find(text, 1, true) and label.Text:find("CROSS", 1, true), name .. " sidewalk faces")
        end
        local sites = child(plot, "Sites")
        assert(#sites:GetChildren() == 9, name .. " site key count")
        for _, code in siteCodes do
            local site = child(sites, code)
            assert(site:GetAttribute("SiteKey") == id .. ":" .. code, name .. " missing site key " .. code)
        end
        local wheat = child(sites, "WH")
        close(wheat:GetAttribute("Walk"), position(gate,-21.5,145), name .. " F")
        close(wheat:GetAttribute("WalkCore"), position(gate,-39.5,145), name .. " seed")
        close(wheat:GetAttribute("Stock1"), position(gate,-39.5,126), name .. " S")
        local field = child(wheat, "Seed")
        close(field.Size, V(36, .02, 36), name .. " 36-stud bed")
        close(field.CFrame.Position, position(gate,-39.5,145,.02), name .. " fixture centre")
        local marks = child(plot, "Marks")
        close(child(marks,"P-Transfer").CFrame.Position, position(gate,50,-15.5,-.23), name .. " P +")
        close(child(marks,"L-Transfer").CFrame.Position, position(gate,0,271,-.23), name .. " L +")
        close(child(marks,"P-Hold").CFrame.Position, position(gate,63,-15.5,-.23), name .. " P -")
        close(child(marks,"L-Hold").CFrame.Position, position(gate,-36,271,-.23), name .. " L -")
    end
end

return {check = check, checkSignClearances = checkSignClearances, gates = gates, position = position}
