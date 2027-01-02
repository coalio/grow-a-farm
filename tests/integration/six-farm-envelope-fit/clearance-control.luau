return function(plots, check, redOnly)
    local plot = plots[6]
    local cap = plot.model.Fences["FieldPost-1"]
    -- At i=149 the .68-wide cap starts .16 beyond F. Move it .25 toward
    -- the band. The centreline stays clear and the cap clips .09 of the edge.
    cap.CFrame += plot:world(0, -.25) - plot.frame.Position
    if redOnly then
        check(plot)
        error("edge-only cap intrusion was accepted")
    end
    local ok, message = pcall(check, plot)
    assert(not ok and tostring(message):find("F 7-stud protected route intersects FieldPost-1", 1, true),
        "wrong cap control outcome: " .. tostring(message))
    print("PASS edge-only cap control rejected: " .. tostring(message))
end
