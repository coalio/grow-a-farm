-- Run in farm-multi.rbxl after the harvest route. The two soil parts have
-- identical tags. Losing one must leave the other view and private stock intact.
local farm = workspace.Farm
local primary = workspace.Plants_Crops
local pad = farm.Crops.Delivery
local marker = pad.Stored
local count = marker.TextLabel.Text
local secondary = farm.North
local soil, delivery = secondary.Soil, secondary.Delivery
assert(soil:GetAttribute("FieldId") == "North")
assert(not secondary.Delivery.Stored.TextLabel.Visible and secondary.Delivery.Stored.TextLabel.Text == "…", "private total on unassigned pad")
local function waitUntil(condition)
    local deadline = os.clock() + 3
    repeat task.wait() until condition() or os.clock() >= deadline
    assert(condition(), "timed out waiting for component state")
end
for _ = 1, 3 do
    waitUntil(function()
        local north = workspace:FindFirstChild("Plants_North")
        return north and #north:GetChildren() > 0
    end)
    soil.Parent = nil
    delivery.Parent = nil
    waitUntil(function() return not workspace:FindFirstChild("Plants_North") and not delivery:FindFirstChild("Stored") end)
    assert(workspace.Plants_Crops == primary and #primary:GetChildren() > 0)
    assert(pad.Stored == marker and marker.TextLabel.Text == count)
    soil.Parent = secondary
    delivery.Parent = secondary
    waitUntil(function() return workspace:FindFirstChild("Plants_North") and delivery:FindFirstChild("Stored") end)
end
local north = workspace.Plants_North
local firstSoil = farm.Crops.Soil
firstSoil.Parent = nil
waitUntil(function() return not workspace:FindFirstChild("Plants_Crops") end)
assert(north == workspace.Plants_North, "unrelated field remounted")
firstSoil.Parent = farm.Crops
waitUntil(function() return workspace:FindFirstChild("Plants_Crops") end)
return "PASS independent field and pad lifetimes"
