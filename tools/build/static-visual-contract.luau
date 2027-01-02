local contract = {}

function contract.validId(value)
    return type(value) == "string" and #value <= 64 and value:match("^[a-z0-9][a-z0-9-]*$") ~= nil
end

function contract.validMeshUri(value)
    return type(value) == "string" and #value <= 33 and value:match("^rbxassetid://[1-9][0-9]*$") ~= nil
end

return contract
