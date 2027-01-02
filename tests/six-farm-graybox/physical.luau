local r = require("@lune/roblox")
local V = r.Vector3.new

local cell = 32
local epsilon = 0.0003
local function key(x, z)
    return math.floor(x / cell) .. ":" .. math.floor(z / cell)
end

-- These planes describe the serialized primitive, including the diagonal of a
-- WedgePart. Intersect an upright line in part space to recover collision height.
local function interval(part, x, z)
    local origin = part.CFrame:PointToObjectSpace(V(x, 0, z))
    local up = part.CFrame:VectorToObjectSpace(V(0, 1, 0))
    local half = part.Size / 2
    local low, high = -math.huge, math.huge
    local function plane(coefficient, limit)
        local start, rate = coefficient:Dot(origin), coefficient:Dot(up)
        if math.abs(rate) < 1e-7 then
            return start <= limit + epsilon
        end
        local t = (limit + epsilon - start) / rate
        if rate > 0 then
            high = math.min(high, t)
        else
            low = math.max(low, t)
        end
        return low <= high
    end
    for _, axis in {V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)} do
        local limit = axis:Dot(half)
        if not plane(axis, limit) or not plane(-axis, limit) then
            return nil
        end
    end
    if part:IsA("WedgePart") and not plane(V(0, 1, -half.Y / half.Z), 0) then
        return nil
    end
    if part:IsA("Part") and part.Shape == r.Enum.PartType.Cylinder then
        assert(math.abs(up.X) > 0.999, "non-upright cylinder in physical test")
        if (origin.Y / half.Y)^2 + (origin.Z / half.Z)^2 > 1 + epsilon then
            return nil
        end
    end
    return low, high
end

return function(world, decorate)
    local buckets = {}
    for _, part in world:GetDescendants() do
        if part:IsA("BasePart") and (part.CanCollide or (decorate and decorate(part))) then
            local frame, half = part.CFrame, part.Size / 2
            local right, up, back = frame.RightVector, frame.UpVector, -frame.LookVector
            local x = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(back.X) * half.Z
            local z = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(back.Z) * half.Z
            for i = math.floor((frame.X - x - epsilon) / cell), math.floor((frame.X + x + epsilon) / cell) do
                for j = math.floor((frame.Z - z - epsilon) / cell), math.floor((frame.Z + z + epsilon) / cell) do
                    local id = i .. ":" .. j
                    buckets[id] = buckets[id] or {}
                    table.insert(buckets[id], part)
                end
            end
        end
    end
    return function(x, z, y, context, surface)
        local highest, topPart = -math.huge, nil
        for _, part in buckets[key(x, z)] or {} do
            local low, high = interval(part, x, z)
            if low then
                if part.CanCollide then
                    assert(low >= y + 10 - 0.003 or high <= y + 0.003,
                        string.format("%s clearance at %.4f,%.4f: %s (%.4f..%.4f)",
                            context, x, z, part:GetFullName(), low, high))
                end
                if high > highest and (part.CanCollide or surface) then
                    highest, topPart = high, part
                end
            end
        end
        assert(math.abs(highest - y) < 0.004,
            string.format("%s floor at %.4f,%.4f expected %.4f got %.4f", context, x, z, y, highest))
        return topPart
    end
end
