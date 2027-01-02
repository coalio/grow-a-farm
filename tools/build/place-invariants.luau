local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local invariants = {}

local mounts = {
    {{"Workspace"}, "Workspace"},
    {{"Workspace", "Field"}, "Model"},
    {{"Lighting"}, "Lighting"},
    {{"ReplicatedFirst"}, "ReplicatedFirst"},
    {{"ReplicatedFirst", "TS", "join"}, "LocalScript"},
    {{"ReplicatedStorage"}, "ReplicatedStorage"},
    {{"ReplicatedStorage", "TS"}, "Folder"},
    {{"ReplicatedStorage", "TS", "definitions", "layout"}, "ModuleScript"},
    {{"ReplicatedStorage", "Packages"}, "Folder"},
    {{"ReplicatedStorage", "rbxts_include", "RuntimeLib"}, "ModuleScript"},
    {{"ReplicatedStorage", "rbxts_include", "Promise"}, "ModuleScript"},
    {{"ReplicatedStorage", "rbxts_include", "node_modules", "@flamework", "core", "out"}, "ModuleScript"},
    {{"ReplicatedStorage", "rbxts_include", "node_modules", "@flamework", "components", "out"}, "ModuleScript"},
    {{"ServerScriptService"}, "ServerScriptService"},
    {{"ServerScriptService", "TS", "main"}, "Script"},
    {{"ServerScriptService", "TS", "services"}, "Folder"},
    {{"ServerScriptService", "TS", "infrastructure"}, "Folder"},
    {{"ServerScriptService", "TS", "infrastructure", "farm-session"}, "ModuleScript"},
    {{"ServerScriptService", "TS", "services", "farming", "farm-service"}, "ModuleScript"},
    {{"ServerStorage"}, "ServerStorage"},
    {{"ServerStorage", "ServerPackages"}, "Folder"},
    {{"StarterPlayer"}, "StarterPlayer"},
    {{"StarterPlayer", "StarterPlayerScripts"}, "StarterPlayerScripts"},
    {{"StarterPlayer", "StarterPlayerScripts", "TS", "main"}, "LocalScript"},
    {{"StarterPlayer", "StarterPlayerScripts", "TS", "controllers"}, "Folder"},
    {{"StarterPlayer", "StarterPlayerScripts", "TS", "components"}, "Folder"},
}

-- Eager imports from the one-field startup graph and pinned framework packages.
local startupModules = {
    "ReplicatedStorage/TS/config",
    "ReplicatedStorage/TS/contracts/field",
    "ReplicatedStorage/TS/contracts/harvest",
    "ReplicatedStorage/TS/definitions/farm",
    "ReplicatedStorage/TS/definitions/items",
    "ReplicatedStorage/TS/definitions/tools",
    "ReplicatedStorage/TS/geometry/geometry",
    "ReplicatedStorage/TS/math/grid",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/baseComponent",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/componentTracker",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/components",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/components/out/utility",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/node_modules/@rbxts/t/lib/ts",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/flamework",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/metadata",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/modding",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/prelude",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/reflect",
    "ReplicatedStorage/rbxts_include/node_modules/@flamework/core/out/utility",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/maid/Maid",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/services",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/signal",
    "ReplicatedStorage/rbxts_include/node_modules/@rbxts/t/lib/ts",
    "ServerScriptService/TS/domain/farming/crop-field",
    "ServerScriptService/TS/domain/farming/farmer",
    "ServerScriptService/TS/domain/inventory/item-stock",
    "ServerScriptService/TS/domain/tools/farm-tool",
    "ServerScriptService/TS/network/farm-projection",
    "ServerScriptService/TS/services/farming/field-registry",
    "ServerScriptService/TS/services/farming/harvest-session",
    "ServerScriptService/TS/world/farm",
    "StarterPlayer/StarterPlayerScripts/TS/components/delivery-component",
    "StarterPlayer/StarterPlayerScripts/TS/components/field-component",
    "StarterPlayer/StarterPlayerScripts/TS/controllers/camera/isometric-camera",
    "StarterPlayer/StarterPlayerScripts/TS/controllers/camera/visibility-controller",
    "StarterPlayer/StarterPlayerScripts/TS/controllers/farming/inventory-controller",
    "StarterPlayer/StarterPlayerScripts/TS/network/attributes",
    "StarterPlayer/StarterPlayerScripts/TS/network/field",
    "StarterPlayer/StarterPlayerScripts/TS/network/stock",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/crops/catalog",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/crops/field-renderer",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/crops/wheat",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/falling-plants",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/shadow",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/sounds",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/swing",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/effects/tools",
    "StarterPlayer/StarterPlayerScripts/TS/presentation/inventory/stacks",
    "StarterPlayer/StarterPlayerScripts/TS/state/fields",
    "StarterPlayer/StarterPlayerScripts/TS/state/stock-mirror",
    "StarterPlayer/StarterPlayerScripts/TS/ui/delivery",
    "StarterPlayer/StarterPlayerScripts/TS/ui/quantity",
    "StarterPlayer/StarterPlayerScripts/TS/ui/rounded",
}

for _, path in startupModules do
    table.insert(mounts, {path:split("/"), "ModuleScript"})
end

local fieldParts = {
    {"Grass", "Part", true},
    {"Spawn", "SpawnLocation", false},
    {"NorthWall", "Part", true},
    {"SouthWall", "Part", true},
    {"EastWall", "Part", true},
    {"WestWall", "Part", true},
}

function invariants.resolve(place, path)
    local current = place
    for _, name in path do
        local child
        for _, instance in current:GetChildren() do
            if instance.Name == name then
                assert(child == nil, "ambiguous path: " .. table.concat(path, "/"))
                child = instance
            end
        end
        assert(child, "missing path: " .. table.concat(path, "/"))
        current = child
    end
    return current
end

function invariants.path(instance)
    local path = {}
    while instance and instance.ClassName ~= "DataModel" do
        table.insert(path, 1, instance.Name)
        instance = instance.Parent
    end
    return path
end

function invariants.validate(place)
    assert(place.ClassName == "DataModel", "expected a DataModel")
    for _, mount in mounts do
        local path, class = mount[1], mount[2]
        local instance = invariants.resolve(place, path)
        local location = table.concat(path, "/")
        assert(instance.ClassName == class, "wrong class: " .. location)
        if instance:IsA("LuaSourceContainer") then
            assert(#instance.Source > 0, "empty critical script: " .. location)
        end
        if instance:IsA("BaseScript") then
            assert(not instance.Disabled, "disabled entry script: " .. location)
            local context = instance.RunContext
            assert(context == roblox.Enum.RunContext.Legacy
                or (class == "Script" and context == roblox.Enum.RunContext.Server),
                "incompatible run context: " .. location)
        end
    end
    for _, definition in fieldParts do
        local name, class, solid = table.unpack(definition)
        local path = {"Workspace", "Field", name}
        local part = invariants.resolve(place, path)
        local location = table.concat(path, "/")
        assert(part.ClassName == class, "wrong class: " .. location)
        assert(part.Anchored and part.CanCollide == solid and part.CanQuery == solid and not part.CanTouch
            and part.CollisionGroup == "Default", "invalid physics: " .. location)
        if class == "SpawnLocation" then
            assert(part.Enabled and part.Neutral, "invalid spawn settings: " .. location)
        end
    end
    assert(place.Workspace.StreamingEnabled, "Workspace streaming must be enabled")
    for _, instance in place:GetDescendants() do
        local name = instance.Name:lower()
        assert(name ~= "lunit" and name ~= "tests" and name ~= "originallayout"
            and not name:match("^farmtest") and not name:match("%.test$") and not name:match("%.spec$"),
            "test dependency or fixture leaked into place: " .. instance:GetFullName())
    end
end

-- Pinned Lune emits ordered XML, including serialized properties, references,
-- attributes, tags and script contents. Hash this representation after reopen.
function invariants.digest(place)
    return serde.hash("sha256", roblox.serializePlace(place, true))
end

function invariants.inventory(place)
    local descendants = place:GetDescendants()
    local assets = {}
    for _, instance in descendants do
        if instance.ClassName == "MeshPart" then
            for _, uri in {mesh = instance.MeshContent.Uri, texture = instance.TextureContent.Uri} do
                assets[uri] = true
            end
        elseif instance.ClassName == "SpecialMesh" then
            for _, uri in {instance.MeshId, instance.TextureId} do
                if uri ~= "" then
                    assets[uri] = true
                end
            end
        end
    end
    local count = 0
    for _ in assets do
        count += 1
    end
    return {instances = #descendants, uniqueMeshAndTextureRefs = assets, uniqueMeshAndTextureCount = count}
end

return invariants
