-- Line-oriented, run-scoped export. Call only after capture has disconnected.
local Export = {}
local format = "FARMBENCH3"
local messageLimit, headerLimit, rowLimit = 896, 8192, 24

function Export.write(capture, metadata, encode, hash, emit)
    assert(capture.result ~= "running" and capture.disconnect(), "disconnect capture before export")
    assert(#metadata.id <= 64 and metadata.id:match("^[%w_%-]+$"), "invalid export run ID")
    local sequence = 0
    local function bodyLimit(kind)
        -- Full message minus version, separators, ID, next sequence, checksum and kind.
        return messageLimit - #format - #metadata.id - #(tostring(sequence + 1)) - 64 - #kind - 5
    end
    local function record(kind, body)
        assert(#body <= bodyLimit(kind) and not body:find("[\r\n]"), "export record exceeds line budget")
        sequence += 1
        local content = kind .. " " .. body
        local envelope = metadata.id .. " " .. sequence .. " "
        local checksum = hash(envelope .. content)
        assert(#checksum == 64, "invalid export checksum width")
        emit(format .. " " .. envelope .. checksum .. " " .. content)
    end

    local header = table.clone(metadata)
    header.units = "seconds"
    header.clock = "os.clock-offset"
    header.renders = capture.count
    header.witnesses = capture.witnesses
    header.markers = #capture.markers
    header.elapsed = capture.stoppedAt
    header.status = capture.result
    header.detail = capture.detail
    local json = encode(header)
    assert(#json <= headerLimit, "export metadata exceeds budget")
    local firstByte = 1
    while firstByte <= #json do
        local kind = if firstByte == 1 then "HEAD" else "META"
        local nextByte = math.min(#json + 1, firstByte + bodyLimit(kind))
        -- Each physical line must itself be UTF-8, even when the JSON spans lines.
        while nextByte <= #json and bit32.band(string.byte(json, nextByte), 0xC0) == 0x80 do
            nextByte -= 1
        end
        record(kind, json:sub(firstByte, nextByte - 1))
        firstByte = nextByte
    end

    for _, marker in capture.markers do
        record("MARK", encode(marker))
    end
    local function stream(kind, count, raw, stride, readDelta)
        local first = 1
        local rows = table.create(rowLimit)
        while first <= count do
            local indexText = tostring(first)
            local budget = bodyLimit(kind) - #indexText - 1
            local bytes = 0
            while #rows < rowLimit and first <= count do
                local offset = (first - 1) * stride
                local row = string.format("%.17g,%.17g",
                    readDelta(raw, offset), buffer.readf64(raw, offset + stride - 8))
                local added = #row + (if #rows == 0 then 0 else 1)
                if bytes + added > budget then break end
                rows[#rows + 1] = row
                bytes += added
                first += 1
            end
            assert(#rows > 0, "one export row exceeds line budget")
            record(kind, indexText .. " " .. table.concat(rows, ";"))
            table.clear(rows)
        end
    end
    stream("RENDER", capture.count, capture.raw, 16, buffer.readf64)
    stream("WITNESS", capture.witnesses, capture.witnessRaw, 12, buffer.readf32)
    record("END", encode({ renders = capture.count, witnesses = capture.witnesses, markers = #capture.markers }))
end

return Export
