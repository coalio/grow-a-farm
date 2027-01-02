local roblox = require("@lune/roblox")
local V = roblox.Vector3.new

local tolerance = .001
local codes = {"HQ", "ST", "MI", "BA", "WH", "LV", "DA", "OR", "WS"}
local Plot = {}
Plot.__index = Plot

local function near(actual, expected, name)
    assert(actual and (actual - expected).Magnitude < tolerance, name .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

function Plot:world(right, inward, y)
    return self.frame:PointToWorldSpace(V(right, y or 0, -inward))
end

function Plot:localPoint(world)
    local point = self.frame:PointToObjectSpace(world)
    return V(point.X, point.Y, -point.Z)
end

function Plot:contains(mark, world)
    local point = mark.CFrame:PointToObjectSpace(world)
    return math.abs(point.X) <= mark.Size.X/2 + tolerance and math.abs(point.Z) <= mark.Size.Z/2 + tolerance
end

function Plot:cell(index)
    local at = self:localPoint(self.seed.CFrame.Position)
    return self:world(at.X + 3*(index%12 - 5.5), at.Z + 3*(5.5 - math.floor(index/12)))
end

function Plot:cellIndex(world)
    if not self:contains(self.seed, world) then
        return nil
    end
    local at = self:localPoint(self.seed.CFrame.Position)
    local point = self:localPoint(world)
    local column = math.clamp(math.floor((point.X - at.X + 18)/3), 0, 11)
    local row = math.clamp(math.floor((at.Z - point.Z + 18)/3), 0, 11)
    return row*12 + column
end

local function readSite(plot, template, code)
    local model = plot.model.Sites[code]
    local key = plot.id .. ":" .. code
    assert(model:IsA("Model") and model:GetAttribute("SiteKey") == key, key .. " SiteKey")
    local min, max = model:GetAttribute("GrossLocalMin"), model:GetAttribute("GrossLocalMax")
    local gross = {min.X, max.X, min.Z, max.Z}
    local expected = template.rectangles["max-" .. code]
    near(min, V(expected[1], 0, expected[3]), key .. " gross min")
    near(max, V(expected[2], 0, expected[4]), key .. " gross max")
    local spec = template.sites[code]
    local ports = {}
    local function read(name, planned)
        local point = plot:localPoint(model:GetAttribute(name))
        near(point, V(planned[1], 0, planned[2]), key .. " " .. name)
        local inner = model:GetAttribute(name .. "Core")
        if #planned == 4 then
            inner = plot:localPoint(inner)
            near(inner, V(planned[3], 0, planned[4]), key .. " " .. name .. "Core")
        else
            assert(inner == nil, key .. " unexpected " .. name .. "Core")
        end
        ports[name] = {point = point, core = inner}
    end
    read("Walk", spec.walk)
    for j, port in spec.stock do
        read("Stock" .. j, port)
    end
    assert(not model:GetAttribute("Stock" .. (#spec.stock + 1)), key .. " extra stock port")
    return {code = code, key = key, model = model, gross = gross,
        core = template.rectangles["core-" .. code], ports = ports}
end

return function(root, survey)
    assert(#root.Plots:GetChildren() == 6 and #survey.plots == 6, "six plot models required")
    local plots = {}
    for id, spec in survey.plots do
        local name = id .. " " .. spec.name
        local model = root.Plots[name]
        assert(model:IsA("Model") and model:GetAttribute("PlotId") == id, name .. " PlotId")
        local frame = model:GetAttribute("PlotFrame")
        local s = if id <= 3 then -1 else 1
        assert(spec.sign == s, name .. " wrong bank")
        near(frame.Position, V(spec.gate[1], 0, spec.gate[2]), name .. " gate")
        near(frame.RightVector, V(0, 0, s), name .. " right")
        near(frame.LookVector, V(s, 0, 0), name .. " inward")
        near(frame.UpVector, V(0, 1, 0), name .. " up")
        near(frame.RightVector:Cross(frame.UpVector), -frame.LookVector, name .. " proper rotation")
        local plot = setmetatable({id = id, model = model, frame = frame, sites = {}}, Plot)
        assert(#model.Sites:GetChildren() == #codes, name .. " Site count")
        for _, code in codes do
            table.insert(plot.sites, readSite(plot, survey.template, code))
        end
        plot.seed = model.Sites.WH.Seed
        plot.pad = model.Marks["D-Closed"]
        plot.collar = model.Sites.WH.UnplantedCollar
        for _, mark in {plot.seed, plot.pad, plot.collar, model.Marks.SeedStockStop} do
            near(mark.CFrame.RightVector, frame.RightVector, mark.Name .. " right")
            near(mark.CFrame.LookVector, frame.LookVector, mark.Name .. " inward")
            assert(not mark.CanCollide and not mark.CanQuery and not mark.CanTouch, mark.Name .. " interferes with interaction")
        end
        local function footprint(mark, right, inward, width, depth)
            local actual = plot:localPoint(mark.CFrame.Position)
            near(V(actual.X, mark.Size.X, actual.Z), V(right, width, inward), name .. " " .. mark.Name)
            assert(math.abs(mark.Size.Z - depth) < tolerance, mark.Name .. " depth")
        end
        footprint(plot.seed, -39.5, 145, 36, 36)
        footprint(plot.collar, -39.5, 145, 38, 38)
        footprint(plot.pad, -17, 136, 7, 7)
        footprint(model.Marks.SeedStockStop, -39.5, 126, 6, .45)
        table.insert(plots, plot)
    end
    return plots
end
