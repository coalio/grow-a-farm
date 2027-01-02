local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local report = serde.decode("json",fs.readFile("dist/place-audit.json"))
local revision = require("@lune/process").args[1]

assert(report.version==1 and report.mode=="apply" and (report.result=="no_candidates" or report.result=="validated"))
assert(report.provenance.sourceRevision==revision,"unexpected production source revision")
for _, check in {"input","eligibility","roundTrip","preservation","rawImmutable","publication"} do
    assert(report.validation[check]=="passed","production report validation " .. check)
end
local function hash(path)
    local data=fs.readFile(path)
    return serde.hash("sha256",data),#data,data
end

for _, item in {
    {"dist/raw/grow-a-farm.rbxl",report.provenance.rawSha256,report.provenance.rawBytes},
    {"dist/grow-a-farm.rbxl",report.after.sha256,report.after.bytes},
} do
    local path,expected,bytes=table.unpack(item)
    local sha,size,data=hash(path)
    assert(sha==expected and size==bytes,"production build identity changed " .. path)
    local place=roblox.deserializePlace(data)
    assert(place.Workspace.StreamingEnabled and not place.Workspace:FindFirstChild("SixFarmGraybox"))
    local field=place.Workspace.Field
    assert(field.Spawn:IsA("SpawnLocation") and field.Spawn.CFrame.Position.Magnitude==.5)
    assert(field.Grass.Size==roblox.Vector3.new(512,4,512) and field.NorthWall.CanCollide)
    assert(place.ServerScriptService.TS.main:IsA("Script"))
    assert(place.ReplicatedFirst.TS.join:IsA("LocalScript"))
    assert(place.StarterPlayer.StarterPlayerScripts.TS.main:IsA("LocalScript"))
    for _, object in place:GetDescendants() do
        local name=object.Name:lower()
        assert(not name:find("graybox",1,true) and name~="lunit" and name~="tests" and name~="originallayout"
            and not name:match("^farmtest") and not name:match("%.test$") and not name:match("%.spec$")
            and object:GetAttribute("PlotFrame")==nil and object:GetAttribute("SiteKey")==nil,
            "review or test content leaked into " .. object:GetFullName())
    end
    print(("PASS reopened %s %d bytes sha256 %s"):format(path,size,sha))
end
assert(hash("tools/build/static-manifest.tsv")==report.provenance.manifestSha256)
assert(hash("tools/build/asset-catalog.tsv")==report.provenance.catalogSha256)
print("PASS production apply report, manifest and catalog identities")
