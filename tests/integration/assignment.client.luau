-- Fresh spawn in local Play. Reorder only this client's replicated attributes.
local gui = game.Players.LocalPlayer.PlayerGui
local count = workspace.Farm.Crops.Delivery.Stored.TextLabel
local assignment, stock = "AssignedFieldId", "FarmStockV1_wheat"
local originalId, originalStock = gui:GetAttribute(assignment), gui:GetAttribute(stock)
assert(originalId == "Crops" and originalStock == "0,0,0,snapshot")
local function publish(key, value)
    gui:SetAttribute(key, value)
    task.wait()
end
local function verify()
    publish(assignment, nil)
    assert(not count.Visible and not workspace:FindFirstChild("wheatStored"))
    publish(stock, "5,0,7,deposit")
    publish(assignment, "unknown")
    assert(not count.Visible and not workspace:FindFirstChild("wheatStored"))
    publish(assignment, originalId)
    assert(count.Visible and count.Text == "7" and #workspace.wheatStored:GetChildren() == 7)
    assert(not workspace:FindFirstChild("Sheaf"), "late assignment replayed a deposit")
    publish(assignment, nil)
    publish(stock, nil)
    publish(assignment, originalId)
    assert(count.Visible and count.Text == "…")
    publish(stock, originalStock)
    assert(count.Text == "0" and #workspace.wheatStored:GetChildren() == 0)
end
local ok, problem = pcall(verify)
publish(assignment, nil)
publish(stock, originalStock)
publish(assignment, originalId)
assert(ok, tostring(problem))
return "PASS missing, unknown and late assignment, late stock"
