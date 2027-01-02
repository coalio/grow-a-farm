local r = require("@lune/roblox")
local enum = r.Enum
local V = r.Vector3.new
local cf = r.CFrame
local parts = { V = V, cf = cf }

local function rgb(red, green, blue)
    return r.Color3.fromRGB(red, green, blue)
end

parts.color = {
    grass = rgb(118, 146, 105), stone = rgb(200, 194, 174), water = rgb(84, 151, 166),
    wood = rgb(114, 89, 68), tree = rgb(67, 102, 73), edge = rgb(101, 128, 88),
    route = rgb(164, 210, 196), asphalt = rgb(70, 76, 80), freight = rgb(81, 85, 104),
    curb = rgb(158, 156, 142), gold = rgb(246, 192, 88), white = rgb(250, 248, 232),
    ink = rgb(25, 52, 49), work = rgb(199, 160, 113), queue = rgb(172, 120, 153),
    soil = rgb(145, 118, 78), reserve = rgb(152, 161, 122), closed = rgb(127, 96, 104),
}

function parts.add(parent, class, name)
    local object = r.Instance.new(class)
    object.Name = name
    object.Parent = parent
    return object
end

function parts.block(parent, name, frame, size, color, collide, class)
    local p = parts.add(parent, class or "Part", name)
    p.Size = size
    p.CFrame = frame
    p.Anchored = true
    p.CanTouch = false
    p.CanCollide = collide
    p.CanQuery = collide
    p.CastShadow = false
    p.Material = enum.Material.SmoothPlastic
    p.Color = parts.color[color]
    if p.ClassName ~= "WedgePart" then
        p.TopSurface, p.BottomSurface = enum.SurfaceType.Smooth, enum.SurfaceType.Smooth
    end
    return p
end

function parts.box(parent, name, x, y, z, w, h, d, color, collide)
    return parts.block(parent, name, cf.new(x, y, z), V(w, h, d), color, collide)
end

function parts.disk(parent, name, x, y, z, radius, height, color, collide)
    local frame = cf.fromMatrix(V(x, y, z), V(0, 1, 0), V(0, 0, 1), V(1, 0, 0))
    local p = parts.block(parent, name, frame, V(height, radius * 2, radius * 2), color, collide)
    p.Shape = enum.PartType.Cylinder
    return p
end

function parts.label(part, face, content)
    local surface = parts.add(part, "SurfaceGui", if face == enum.NormalId.Back then "Reverse" else "Face")
    surface.Face = face
    surface.LightInfluence = 0
    surface.MaxDistance = 100
    surface.SizingMode = enum.SurfaceGuiSizingMode.PixelsPerStud
    surface.PixelsPerStud = 24
    local label = parts.add(surface, "TextLabel", "Text")
    label.Size = r.UDim2.fromScale(1, 1)
    label.Text = content
    label.TextScaled = true
    label.BackgroundTransparency = 1
    label.FontFace = r.Font.fromEnum(enum.Font.GothamBold)
    label.TextColor3 = parts.color.white
    return surface
end

function parts.line(parent, name, a, b, width, height, color, collide)
    local frame = cf.lookAt((a + b) / 2, b)
    return parts.block(parent, name, frame, V(width, height, (b - a).Magnitude), color, collide)
end

function parts.arrow(parent, name, center, ahead, size, color)
    local side = V(-ahead.Z, 0, ahead.X)
    local tip = center + ahead * size / 2
    for k, sign in {-1, 1} do
        local tail = center - ahead * size / 2 + side * sign * size / 2
        parts.line(parent, name .. "-" .. k, tail, tip, .28, .02, color, false)
    end
end

parts.face = enum.NormalId
return parts
