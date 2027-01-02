local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local graybox = fs.readFile("dist/six-farm-graybox.rbxl")
local placement = fs.readFile("world/six-farm-graybox/placement.json")
assert(serde.hash("sha256", graybox) == "2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43", "COA-31 place pin")
assert(serde.hash("sha256", placement) == "be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793", "COA-31 placement pin")
local root = roblox.deserializePlace(graybox).Workspace.SixFarmGraybox
local survey = serde.decode("json", placement)
local plots = require("./scene")(root, survey)
local field = require("./fields")

for _, plot in plots do
    field(plot)
    print("PASS " .. plot.model.Name .. " starter boundary, rows, inverse and D")
end

local process = require("@lune/process")
local mode = process.args[1]
assert(#process.args <= 1 and (not mode or mode == "--overlay" or mode == "--cap-red" or mode == "--controls"),
    "usage: check.luau [--overlay | --cap-red | --controls]")
require("./geometry-controls")()
local fit = require("./fit")
local check = fit(root, survey.template)
local control = require("./clearance-control")
if mode == "--cap-red" or mode == "--controls" then
    control(plots, check, mode == "--cap-red")
    return
end

local reports, findings = {}, 0
for _, plot in plots do
    local report = check(plot)
    table.insert(reports, report)
    findings += #report.findings
end
if mode == "--overlay" then
    require("./overlay")(plots, reports, serde.hash("sha256", graybox))
end
control(plots, check, false)
assert(findings == 0, ("%d starter cap overlaps in the pinned graybox"):format(findings))
