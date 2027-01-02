local V = require("@lune/roblox").Vector3.new

local function close(actual, expected, note)
    assert((actual - expected).Magnitude < .001, note .. ": " .. tostring(actual))
end

return function(plot)
    local seed, pad = plot.seed, plot.pad
    local center = seed.CFrame.Position
    local s = math.sign(plot.frame.X)
    assert(plot:contains(seed, plot:world(-57.5, 127)), "closed lower seed corner")
    assert(plot:contains(seed, plot:world(-21.5, 163)), "closed upper seed corner")
    close(plot:localPoint(center), V(-39.5, .02, 145), "seed local center")
    close(plot:world(-21.5, 145) - plot:world(-39.5, 145), V(0, 0, 18*s), "F heading")
    close(plot:world(-17, 136) - plot:world(-39.5, 145), V(-9*s, 0, 22.5*s), "D heading")
    close(plot:cell(0) - V(center.X, 0, center.Z), V(16.5*s, 0, -16.5*s), "first cell")
    close(plot:cell(11) - plot:cell(0), V(0, 0, 33*s), "columns")
    close(plot:cell(12) - plot:cell(0), V(-3*s, 0, 0), "row reset")
    close(plot:cell(143) - V(center.X, 0, center.Z), V(-16.5*s, 0, 16.5*s), "last cell")
    for index = 0, 143 do
        local world = plot:cell(index)
        assert(plot:contains(seed, world) and not plot:contains(pad, world))
        assert(plot:cellIndex(world) == index, "inverse index " .. index)
    end
    for _, dr in {-1, 1} do
        for _, di in {-1, 1} do
            local column, row = if dr < 0 then 0 else 11, if di > 0 then 0 else 11
            assert(plot:cellIndex(plot:world(-39.5 + dr*18, 145 + di*18)) == row*12 + column,
                "inclusive seed corner maps to edge cell")
            assert(plot:cellIndex(plot:world(-39.5 + dr*18.01,145 + di*18)) == nil,
                "outside seed corner has no cell")
            for _, mark in {seed, pad} do
                local at = plot:localPoint(mark.CFrame.Position)
                local a, b = dr * mark.Size.X/2, di * mark.Size.Z/2
                assert(plot:contains(mark, plot:world(at.X + a, at.Z + b)), mark.Name .. " inclusive corner")
                assert(not plot:contains(mark, plot:world(at.X + a + dr*.01, at.Z + b)), mark.Name .. " outside r")
                assert(not plot:contains(mark, plot:world(at.X + a, at.Z + b + di*.01)), mark.Name .. " outside i")
            end
        end
    end
end
