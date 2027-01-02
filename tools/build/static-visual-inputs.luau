local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local contract = require("./static-visual-contract")

local inputs = {}

local function rows(bytes, header, width)
    assert(bytes:sub(-1) == "\n", "table must end with a newline")
    local lines = bytes:sub(1, -2):split("\n")
    assert(lines[1] == header, "unsupported table header: expected " .. header)
    local result = {}
    for index = 2, #lines do
        local columns = lines[index]:split("\t")
        assert(#columns == width, "invalid column count at " .. header .. " line " .. index)
        table.insert(result, columns)
    end
    return result
end

local function decodeModel(path)
    local bytes = fs.readFile(path)
    assert(bytes:sub(1, 8) == "<roblox!", "expected a binary .rbxm")
    local roots = roblox.deserializeModel(bytes)
    assert(#roots == 1, "replacement model must contain exactly one root")
    return {root = roots[1], sha256 = serde.hash("sha256", bytes)}
end

function inputs.load(manifest, catalog, pathGuard)
    local manifestBytes, catalogBytes = fs.readFile(manifest), fs.readFile(catalog)
    local assets = {}
    local catalogDirectory = catalog:match("^(.+)/[^/]+$")
    for _, row in rows(catalogBytes, "static-visual-catalog-v1", 3) do
        local assetId, mesh, filename = table.unpack(row)
        assert(contract.validId(assetId) and contract.validMeshUri(mesh) and filename:match("^[a-z0-9][a-z0-9-]*%.rbxm$"),
            "invalid catalog row for " .. assetId)
        assert(not assets[assetId], "duplicate catalog ID: " .. assetId)
        local path = pathGuard.input(catalogDirectory .. "/" .. filename, ".rbxm")
        assert(path:match("^(.+)/[^/]+$") == catalogDirectory, "replacement model must be beside the catalog")
        assets[assetId] = {path = path, filename = filename, mesh = mesh}
    end

    local entries, chunks, selected = {}, {}, {}
    for _, row in rows(manifestBytes, "static-visual-manifest-v1", 4) do
        local sourceId, chunkId, sourceMesh, replacementId = table.unpack(row)
        assert(contract.validId(sourceId) and contract.validId(chunkId)
            and contract.validMeshUri(sourceMesh) and contract.validId(replacementId),
            "invalid manifest row for " .. sourceId)
        assert(not entries[sourceId], "duplicate manifest source ID: " .. sourceId)
        assert(not chunks[chunkId], "duplicate manifest chunk ID: " .. chunkId)
        entries[sourceId] = {chunkId = chunkId, mesh = sourceMesh, replacementId = replacementId}
        chunks[chunkId] = true
        selected[replacementId] = true
    end
    local models = {}
    for assetId in selected do
        local asset = assets[assetId]
        if asset then
            local model = models[asset.path]
            if not model then
                local ok, decoded = pcall(decodeModel, asset.path)
                model = if ok then decoded else {error = (tostring(decoded):gsub("^.-:%d+: ", ""))}
                models[asset.path] = model
            end
            asset.model = model
        end
    end
    return entries, assets, {
        manifestSha256 = serde.hash("sha256", manifestBytes),
        catalogSha256 = serde.hash("sha256", catalogBytes),
    }
end

return inputs
