local p = require("./parts")
local cf, V = p.cf, p.V

local colors = {
    Grade = "grass", Berm = "edge", Plaza = "stone", Ring = "route", Arm = "route",
    I = "route", O = "route", Link = "route", Refuge = "stone",
    ["Crossing-C"] = "asphalt", ["Crossing-T"] = "freight",
    ["Curb-C"] = "curb", ["Curb-T"] = "curb", ["Curb-P"] = "curb", ["Curb-L"] = "curb",
    Apron = "stone", Sill = "gold",
}

local thickness = .5
local epsilon = .0001

local function point(x, z, height, dx, dz)
    return V(x, height + x * dx + z * dz, z)
end

local function rightTriangle(parent, name, right, raised, endPoint, normal, color)
    local side, back = raised - right, right - endPoint
    if math.min(side.Magnitude, back.Magnitude) < epsilon then
        return
    end
    local y, z = side.Unit, back.Unit
    local center = (raised + endPoint) / 2 - normal * thickness / 2
    p.block(parent, name, cf.fromMatrix(center, y:Cross(z), y, z),
        V(thickness, side.Magnitude, back.Magnitude), color, true, "WedgePart")
end

local function triangle(parent, name, a, b, c, normal, color)
    local ab, bc, ca = (a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude
    if bc >= ab and bc >= ca then
        a, b, c = b, c, a
    elseif ca >= ab and ca >= bc then
        a, b, c = c, a, b
    end
    local base = b - a
    if base.Magnitude < epsilon then
        return
    end
    local foot = a + base.Unit * (c - a):Dot(base.Unit)
    rightTriangle(parent, name .. "a", foot, c, a, normal, color)
    rightTriangle(parent, name .. "b", foot, c, b, normal, color)
end

local function cell(parent, name, label, z0, z1, x, height, dx, dz)
    local a, b = point(x[1], z0, height, dx, dz), point(x[2], z0, height, dx, dz)
    local c, d = point(x[3], z1, height, dx, dz), point(x[4], z1, height, dx, dz)
    local normal = V(-dx, 1, -dz).Unit
    local color = assert(colors[label], label)
    local left = math.max(x[1], x[4])
    local right = math.min(x[2], x[3])
    if right - left >= epsilon then
        local al, ar = point(left,z0,height,dx,dz), point(right,z0,height,dx,dz)
        local dl, dr = point(left,z1,height,dx,dz), point(right,z1,height,dx,dz)
        local side, back = ar-al, dl-al
        p.block(parent, name, cf.fromMatrix((al + dr) / 2 - normal * thickness / 2, side.Unit, normal, back.Unit),
            V(side.Magnitude, thickness, back.Magnitude), color, true)
        if left - x[1] > epsilon then
            rightTriangle(parent, name .. "-W", al, a, dl, normal, color)
        elseif left - x[4] > epsilon then
            rightTriangle(parent, name .. "-W", dl, d, al, normal, color)
        end
        if x[2] - right > epsilon then
            rightTriangle(parent, name .. "-E", ar, b, dr, normal, color)
        elseif x[3] - right > epsilon then
            rightTriangle(parent, name .. "-E", dr, c, ar, normal, color)
        end
    else
        triangle(parent, name .. "L", a, b, c, normal, color)
        triangle(parent, name .. "R", a, c, d, normal, color)
    end
end

return function(root, records)
    local ground = p.add(root, "Folder", "Terrain")
    local chunks = {}
    local function chunk(x, z)
        local name = ("%d,%d"):format(math.floor(x / 125), math.floor(z / 125))
        if not chunks[name] then
            chunks[name] = p.add(ground, "Model", name)
        end
        return chunks[name]
    end
    for index, row in records do
        local label, z0, z1, x, height, dx, dz = table.unpack(row)
        local cx, cz = (x[1] + x[2] + x[3] + x[4]) / 4, (z0 + z1) / 2
        cell(chunk(cx, cz), label .. "-" .. index, label, z0, z1, x, height, dx, dz)
    end
    local z = -612
    while z < 612 do
        local z1 = math.min(612, (math.floor(z / 125) + 1) * 125)
        for x = -500, 375, 125 do
            p.box(chunk(x + 62.5, (z + z1) / 2), "Foundation", x + 62.5, -2.125, (z + z1) / 2,
                125, 3.75, z1 - z, "asphalt", true)
        end
        z = z1
    end
end
