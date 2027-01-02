local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local mode, path = table.unpack(process.args)
assert(#process.args <= 2 and (not mode or mode == "--fit" or mode == "--overlay" or mode == "--cap-red" or mode == "--controls"),
    "usage: check.luau [--fit | --overlay | --cap-red | --controls] [graybox.rbxl]")
local graybox = fs.readFile(path or "dist/six-farm-graybox.rbxl")
local placement = fs.readFile("world/six-farm-graybox/placement.json")
local grayboxHash = serde.hash("sha256", graybox)
local placementHash = serde.hash("sha256", placement)
assert(grayboxHash == "2cb28b51f39822e3b93edb36e3d110ba9774c312156cc554160cd58731f02b1a",
    "COA-41 corrected graybox pin mismatch: " .. grayboxHash)
assert(placementHash == "be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793", "COA-31 placement pin")
local root = roblox.deserializePlace(graybox).Workspace.SixFarmGraybox
local survey = serde.decode("json", placement)
local plots = require("./scene")(root, survey)
local field = require("./fields")

for _, plot in plots do
    field(plot)
    print("PASS " .. plot.model.Name .. " starter boundary, rows, inverse and D")
end

require("./geometry-controls")()
local fit = require("./fit")
local check = fit(root, survey.template)
local control = require("./clearance-control")
if mode == "--cap-red" or mode == "--controls" then
    control(plots, survey.template, check, mode == "--cap-red")
    return
end

local reports = {}
for _, plot in plots do
    table.insert(reports, check(plot))
end
control(plots, survey.template, check, false)
if mode == "--overlay" then
    require("./overlay")(plots, reports, grayboxHash, placementHash)
end
