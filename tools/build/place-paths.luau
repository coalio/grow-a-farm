local fs = require("@lune/fs")
local process = require("@lune/process")

local paths = {}

local function command(name, args)
    local result = process.exec(name, args)
    assert(result.ok, name .. " failed: " .. result.stderr)
    return (result.stdout:gsub("\n$", ""))
end

local function canonical(path, missing)
    assert(#path > 0 and not path:find("[%c]"), "invalid file path")
    return command("realpath", {if missing then "-m" else "-e", "--", path})
end

local function fileIdentity(path)
    return command("stat", {"-Lc", "%d:%i", "--", path})
end

function paths.new(raw, final, report)
    local outputRoot = canonical(".", false) .. "/dist/"
    local inputs = {}
    local outputs = {}
    local function distinct(path, identity, other)
        assert(path ~= other.path and (identity == nil or identity ~= other.identity),
            "file alias: " .. path .. " and " .. other.path)
    end
    local function input(arg, suffix)
        local path = canonical(arg, false)
        assert(path:sub(-#suffix) == suffix and fs.isFile(path), "expected " .. suffix .. " file: " .. path)
        local identity = fileIdentity(path)
        for _, output in outputs do
            distinct(path, identity, output)
        end
        table.insert(inputs, {path = path, identity = identity})
        return path
    end
    local function output(arg, suffix)
        assert(not process.exec("test", {"-L", arg}).ok, "output is a symlink: " .. arg)
        local path = canonical(arg, true)
        assert(path:sub(1, #outputRoot) == outputRoot, "output must be under dist: " .. path)
        assert(path:sub(-#suffix) == suffix, "expected " .. suffix .. " path: " .. path)
        local directory = path:match("^(.+)/[^/]+$")
        assert(directory and fs.isDir(directory), "output directory must already exist: " .. path)

        local identity
        if fs.isFile(path) then
            identity = fileIdentity(path)
        else
            assert(not fs.metadata(path).exists, "output is not a regular file: " .. path)
        end
        for _, existing in inputs do
            distinct(path, identity, existing)
        end
        for _, existing in outputs do
            distinct(path, identity, existing)
        end
        assert(identity == nil or command("stat", {"-Lc", "%h", "--", path}) == "1",
            "output has multiple hard links: " .. path)
        table.insert(outputs, {path = path, identity = identity})
        return path
    end

    return {
        raw = input(raw, ".rbxl"),
        final = output(final, ".rbxl"),
        report = output(report, ".json"),
        input = input,
    }
end

function paths.temporary(destination)
    return command("mktemp", {"--", destination .. ".candidate.XXXXXXXX"})
end

function paths.publish(candidate, output)
    command("mv", {"-fT", "--", candidate, output})
end

return paths
