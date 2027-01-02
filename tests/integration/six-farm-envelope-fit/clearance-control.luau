local G = require("./geometry")

return function(plots, template, check, redOnly)
    local plot = plots[6]
    local cap = plot.model.Fences["FieldPost-1"]
    local original = cap.CFrame
    local approach = template.bands.approach
    local a, b = table.unpack(approach.paths[1])
    local band = G.rect({a[1], b[1], a[2] - approach.width/2, a[2] + approach.width/2}, "F", 10)
    assert(not G.overlap(band, G.part(plot, cap)), "Willow control already intrudes before mutation")
    -- Move toward F in local i only, clipping its edge while leaving its center free.
    cap.CFrame += plot:world(0, -.25) - plot.frame.Position
    local intrusion = G.part(plot, cap)
    assert(intrusion.min.Y > a[2] and G.overlap(band, intrusion), "Willow control must strike only the edge of F")
    assert(math.abs(band.max.Y - intrusion.min.Y - .09) < G.epsilon, "Willow control must clip .09 stud of F")
    if redOnly then
        check(plot)
        error("edge-only cap intrusion was accepted")
    end
    local ok, message = pcall(check, plot)
    cap.CFrame = original
    assert(not ok and tostring(message):find("F 7-stud protected route intersects FieldPost-1", 1, true),
        "wrong cap control outcome: " .. tostring(message))
    print("PASS edge-only cap control rejected: " .. tostring(message))
end
