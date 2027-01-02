local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local beforePath, afterPath = table.unpack(process.args)
assert(#process.args == 2, "usage: field-cap-delta.luau <original.rbxl> <corrected.rbxl>")
local beforeBytes = fs.readFile(beforePath)
assert(serde.hash("sha256", beforeBytes) == "2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43",
    "original graybox pin")
local placement = fs.readFile("world/six-farm-graybox/placement.json")
assert(serde.hash("sha256", placement) == "be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793",
    "placement pin")
local survey = serde.decode("json", placement)
local before = roblox.deserializePlace(beforeBytes)
local after = roblox.deserializePlace(fs.readFile(afterPath))

local V, cf = roblox.Vector3.new, roblox.CFrame
local epsilon = .001
-- The rebuilt place stores float32 positions. The banks' 0.05-stud
-- difference can round by up to 0.000019 stud on the surveyed world Z axis.
local positionRoundoff = .00002
local function sameFrame(actual, expected, name, capZ)
    local a, b = {actual:GetComponents()}, {expected:GetComponents()}
    for i, value in a do
        local tolerance = if capZ and i == 3 then positionRoundoff else 0
        assert(math.abs(value - b[i]) <= tolerance,
            ("%s CFrame component %d: %.9g vs %.9g"):format(name, i, value, b[i]))
    end
end

local function insideCap(cap, point)
    local localPoint = cap.CFrame:PointToObjectSpace(point)
    local half = cap.Size / 2
    assert(math.abs(localPoint.X) + epsilon < half.X and math.abs(localPoint.Y) + epsilon < half.Y
        and math.abs(localPoint.Z) + epsilon < half.Z, cap:GetFullName() .. " does not enclose rail end")
end

local function checkJoin(rail, cap, endSign)
    local half = rail.Size / 2
    -- The end face and a second section inside the rail must both be
    -- enclosed. Testing each face corner gives positive 3D engagement.
    for _, depth in {0, .1} do
        for _, x in {-half.X, half.X} do
            for _, y in {-half.Y, half.Y} do
                insideCap(cap, rail.CFrame:PointToWorldSpace(V(x, y, endSign * (half.Z - depth))))
            end
        end
    end
end

local railPoints = survey.template.rails["field-rail"]
local beforePlots = before.Workspace.SixFarmGraybox.Plots
local afterPlots = after.Workspace.SixFarmGraybox.Plots
assert(#beforePlots:GetChildren() == 6 and #afterPlots:GetChildren() == 6 and #survey.plots == 6, "plot roots")
local targets = {}
local joins = 0
for id, spec in survey.plots do
    local name = id .. " " .. spec.name
    local original, corrected = beforePlots[name], afterPlots[name]
    assert(original.ClassName == "Model" and corrected.ClassName == "Model", name .. " plot classes")
    assert(original:GetAttribute("PlotId") == id and corrected:GetAttribute("PlotId") == id, name .. " plot key")
    local s = if id <= 3 then -1 else 1
    assert(spec.sign == s, name .. " survey bank")
    local frame = cf.fromMatrix(V(spec.gate[1], 0, spec.gate[2]), V(0, 0, s), V(0, 1, 0), V(-s, 0, 0))
    sameFrame(original:GetAttribute("PlotFrame"), frame, name .. " original rotation")
    sameFrame(corrected:GetAttribute("PlotFrame"), frame, name .. " corrected rotation")
    local seed = corrected.Sites.WH.Seed
    local seedRight = frame:PointToObjectSpace(seed.CFrame.Position).X
    local caps = {}
    for j, at in railPoints do
        local label = "FieldPost-" .. j
        local old, new = original.Fences[label], corrected.Fences[label]
        local r, i = table.unpack(at)
        local offset = if j == 3 or j == 4 then -.05 else .05
        assert(old.ClassName == "Part" and new.ClassName == "Part" and new.Shape == roblox.Enum.PartType.Block,
            name .. " " .. label .. " class and shape")
        assert(new.Anchored and new.CanCollide and new.CanQuery and not new.CanTouch and not new.CastShadow,
            name .. " " .. label .. " physical flags")
        assert((new.Size - V(.68, 3, .68)).Magnitude < epsilon, name .. " " .. label .. " dimensions")
        sameFrame(old.CFrame, frame * cf.new(r, 1.5, -i), name .. " original " .. label, true)
        targets[old] = {instance = new, cframe = frame * cf.new(r + offset, 1.5, -i)}
        local delta = new.CFrame.Position - old.CFrame.Position
        assert((delta - frame.RightVector * offset).Magnitude < positionRoundoff, name .. " " .. label .. " signed displacement")
        local clearance = math.abs(frame:PointToObjectSpace(new.CFrame.Position).X - seedRight) - (seed.Size.X + new.Size.X)/2
        assert(math.abs(clearance - .01) < epsilon, name .. " " .. label .. " starter side clearance")
        caps[j] = new
    end
    local sections = {}
    for _, rail in corrected.Fences:GetChildren() do
        local j = tonumber(rail.Name:match("^FieldRail%-(%d+)$"))
        if j then
            assert(caps[j] and caps[j+1], rail:GetFullName() .. " unknown segment")
            sections[j] = sections[j] or {}
            local level = if rail.CFrame.Y < 1 then 1 else 2
            assert(not sections[j][level], rail:GetFullName() .. " duplicate level")
            sections[j][level] = rail
            checkJoin(rail, caps[j], 1)
            checkJoin(rail, caps[j+1], -1)
            joins += 2
        end
    end
    for j = 1, #railPoints - 1 do
        assert(sections[j] and sections[j][1] and sections[j][2], name .. " lacks both rail levels")
    end
    local stockStop = frame:PointToObjectSpace(corrected.Marks.SeedStockStop.CFrame.Position)
    for _, frontRail in sections[4] do
        local front = frame:PointToObjectSpace(frontRail.CFrame.Position)
        assert(math.abs((-front.Z - frontRail.Size.X / 2) - (-stockStop.Z) - .55) < epsilon, name .. " S to front rail")
    end
    print("PASS " .. name .. " six cap placements, 20 rail-end joins including both near corners and S front rail")
end

local instances, otherFrames, moved = 0, 0, 0
local function compare(old, new)
    assert(old.Name == new.Name and old.ClassName == new.ClassName, "object identity at " .. old:GetFullName())
    instances += 1
    local target = targets[old]
    if target then
        assert(new == target.instance, "cap at wrong hierarchy path")
        sameFrame(new.CFrame, target.cframe, new:GetFullName(), true)
        moved += 1
    elseif old:IsA("BasePart") or old:IsA("Attachment") then
        sameFrame(new.CFrame, old.CFrame, old:GetFullName())
        otherFrames += 1
    end
    local kids, updated = old:GetChildren(), new:GetChildren()
    assert(#kids == #updated, "hierarchy changed at " .. old:GetFullName())
    for i, child in kids do
        compare(child, updated[i])
    end
end

compare(before, after)
assert(moved == 36 and joins == 120, "incomplete field-cap delta")
print(("PASS %d instances including root, %d unchanged object CFrames, %d signed cap displacements, %d rail joins")
    :format(instances, otherFrames, moved, joins))
