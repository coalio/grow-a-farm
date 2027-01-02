local roblox = require("@lune/roblox")
local V2 = roblox.Vector2.new
local G = {epsilon = .001}

function G.point(v)
    return V2(v.X, v.Z)
end

local function quad(center, right, inward, low, high, name)
    local vertices = {center-right-inward, center+right-inward, center+right+inward, center-right+inward}
    local reach = V2(math.abs(right.X) + math.abs(inward.X), math.abs(right.Y) + math.abs(inward.Y))
    return {name = name, center = center, low = low, high = high, vertices = vertices,
        axes = {right.Unit, inward.Unit}, min = center-reach, max = center+reach}
end

function G.rect(bounds, name, high, low)
    local r0, r1, i0, i1 = table.unpack(bounds)
    assert(r1 > r0 and i1 > i0, name .. " empty footprint")
    return quad(V2((r0+r1)/2, (i0+i1)/2), V2((r1-r0)/2, 0), V2(0, (i1-i0)/2), low or 0, high, name)
end

function G.strip(a, b, width, name)
    local inward = (b - a)/2
    assert(inward.Magnitude > G.epsilon, name .. " zero-length strip")
    local right = V2(-inward.Y, inward.X).Unit * width/2
    return quad((a+b)/2, right, inward, 0, 10, name)
end

local function disk(center, radius, low, high, name)
    local reach = V2(radius, radius)
    return {name = name, center = center, radius = radius, low = low, high = high, min = center-reach, max = center+reach}
end

function G.join(center, radius, name)
    return disk(center, radius, 0, 10, name)
end

function G.part(plot, part, protectedHeight)
    assert(part:IsA("Part"), "unsupported upright proxy " .. part:GetFullName())
    local location = plot:localPoint(part.CFrame.Position)
    local half = part.Size/2
    if part.Shape == roblox.Enum.PartType.Cylinder then
        assert(math.abs(part.CFrame.RightVector.Y) > .9999 and math.abs(half.Y-half.Z) < G.epsilon,
            "expected upright circular proxy " .. part:GetFullName())
        return disk(G.point(location), half.Y, if protectedHeight then 0 else location.Y-half.X,
            protectedHeight or location.Y+half.X, part.Name)
    end
    assert(part.Shape == roblox.Enum.PartType.Block and math.abs(part.CFrame.UpVector.Y-1) < G.epsilon,
        "expected upright block " .. part:GetFullName())
    local function along(vector)
        local localVector = plot.frame:VectorToObjectSpace(vector)
        return V2(localVector.X, -localVector.Z)
    end
    return quad(G.point(location), along(part.CFrame.RightVector)*half.X, along(part.CFrame.LookVector)*half.Z,
        if protectedHeight then 0 else location.Y-half.Y, protectedHeight or location.Y+half.Y, part.Name)
end

function G.bounds(shape)
    return {shape.min.X, shape.max.X, shape.min.Y, shape.max.Y}
end

local function projected(shape, axis)
    if shape.radius then
        local mid = shape.center:Dot(axis)
        return mid-shape.radius, mid+shape.radius
    end
    local low, high = math.huge, -math.huge
    for _, point in shape.vertices do
        local value = point:Dot(axis)
        low, high = math.min(low, value), math.max(high, value)
    end
    return low, high
end

local function axisDepth(a, b, axis)
    local a0, a1 = projected(a, axis)
    local b0, b1 = projected(b, axis)
    return math.min(a1, b1) - math.max(a0, b0)
end

-- Open overlaps require penetration beyond the tolerance. Closed exclusions
-- include touching, with the same allowance for serialization roundoff.
function G.overlap(a, b, closed)
    local threshold = if closed then -G.epsilon else G.epsilon
    local depth = math.min(a.max.X-b.min.X, b.max.X-a.min.X, a.max.Y-b.min.Y, b.max.Y-a.min.Y,
        a.high-b.low, b.high-a.low)
    if depth <= threshold then
        return false
    end
    if a.radius and b.radius then
        return a.radius + b.radius - (a.center-b.center).Magnitude > threshold
    end
    for _, axis in a.axes or {} do
        depth = math.min(depth, axisDepth(a, b, axis))
    end
    for _, axis in b.axes or {} do
        depth = math.min(depth, axisDepth(a, b, axis))
    end
    if a.radius or b.radius then
        local circle, polygon = if a.radius then a else b, if a.radius then b else a
        local nearest, distance = nil, math.huge
        for _, vertex in polygon.vertices do
            local delta = vertex-circle.center
            if delta.Magnitude < distance then
                nearest, distance = delta, delta.Magnitude
            end
        end
        if distance > G.epsilon then
            depth = math.min(depth, axisDepth(a, b, nearest.Unit))
        end
    end
    return depth > threshold
end

function G.describe(plot, shape)
    local lo = plot:world(shape.min.X, shape.min.Y, shape.low)
    local hi = plot:world(shape.max.X, shape.max.Y, shape.high)
    return ("%s local r[%.4f,%.4f] i[%.4f,%.4f] y[%.4f,%.4f], world X[%.4f,%.4f] Z[%.4f,%.4f]"):format(
        shape.name, shape.min.X, shape.max.X, shape.min.Y, shape.max.Y, shape.low, shape.high,
        math.min(lo.X, hi.X), math.max(lo.X, hi.X), math.min(lo.Z, hi.Z), math.max(lo.Z, hi.Z))
end

function G.subtract(bounds, cut)
    local r0, r1, i0, i1 = table.unpack(bounds)
    local a, b = math.max(r0, cut[1]), math.min(r1, cut[2])
    local c, d = math.max(i0, cut[3]), math.min(i1, cut[4])
    if a >= b or c >= d then
        return {bounds}
    end
    local result = {}
    for _, box in {{r0,a,i0,i1}, {b,r1,i0,i1}, {a,b,i0,c}, {a,b,d,i1}} do
        if box[2] > box[1] and box[4] > box[3] then
            table.insert(result, box)
        end
    end
    return result
end

return G
