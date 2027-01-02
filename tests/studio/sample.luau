-- Test-only render diagnostics. Primary rows are (dt f64, clock f64);
-- independently delivered witness rows are (dt f32, clock f64). All in seconds.
local Sample = {}
local renderStride, witnessStride = 16, 12

function Sample.detail(failure)
    local text = tostring(failure)
    if #text > 600 then text = text:sub(1, utf8.offset(text, 0, 601) - 1) end
    return text
end

function Sample.new(clock, frameLimit, markerLimit, durationLimit, onStop)
    local capture = {
        count = 0,
        witnesses = 0,
        markers = table.create(markerLimit),
        result = "running",
    }
    local started = clock()
    local lastElapsed = 0
    local connection, unbind

    function capture.elapsed()
        local elapsed = clock() - started
        assert(elapsed >= lastElapsed and elapsed < math.huge, "invalid monotonic clock")
        lastElapsed = elapsed
        return elapsed
    end

    function capture.fail(failure)
        capture.result = "error"
        capture.detail = Sample.detail(failure)
    end

    function capture.disconnect()
        if connection then
            local ok, failure = pcall(function() connection:Disconnect() end)
            if ok then connection = nil else capture.fail(failure) end
        end
        if unbind then
            local ok, failure = pcall(unbind)
            if ok then unbind = nil else capture.fail(failure) end
        end
        return not (connection or unbind)
    end

    function capture.stop(result)
        if capture.result ~= "running" then return end
        capture.result = result
        capture.disconnect()
        local ok, failure = pcall(capture.elapsed)
        if not ok then capture.fail(failure) end
        capture.stoppedAt = lastElapsed
        if onStop then onStop() end
    end

    function capture.check()
        if capture.result == "running" and capture.elapsed() > durationLimit then
            capture.stop("duration-overflow")
        end
        assert(capture.result == "running", capture.result)
    end

    function capture.mark(marker)
        capture.check()
        if #capture.markers == markerLimit then
            capture.stop("marker-overflow")
            capture.check()
        end
        marker.row = capture.count -- A row boundary only.
        marker.elapsed = capture.elapsed()
        table.insert(capture.markers, marker)
    end

    function capture.run(body)
        local ok, detail = xpcall(body, debug.traceback)
        if not ok and capture.result == "running" then
            capture.detail = Sample.detail(detail)
        end
        capture.stop(if ok then "complete" else "error")
    end

    function capture.observe(runService, binding, priority)
        assert(capture.result == "running" and not capture.raw, "observer already stopped or installed")
        local raw = buffer.create(frameLimit * renderStride)
        local witnessRaw = buffer.create(frameLimit * witnessStride)
        capture.raw, capture.witnessRaw = raw, witnessRaw

        local function record(dt, isWitness)
            local elapsed = capture.elapsed()
            if elapsed > durationLimit then
                capture.stop("duration-overflow")
                return
            end
            local count = if isWitness then capture.witnesses else capture.count
            if count == frameLimit then
                capture.stop(if isWitness then "witness-overflow" else "frame-overflow")
                return
            end
            assert(type(dt) == "number" and dt > 0 and dt <= durationLimit, "invalid render interval")
            if isWitness then
                local offset = count * witnessStride
                buffer.writef32(witnessRaw, offset, dt)
                buffer.writef64(witnessRaw, offset + 4, elapsed)
                capture.witnesses = count + 1
            else
                local offset = count * renderStride
                buffer.writef64(raw, offset, dt)
                buffer.writef64(raw, offset + 8, elapsed)
                capture.count = count + 1
            end
        end

        local function collect(dt, isWitness)
            -- A signal callback does not execute on the route's protected stack.
            if capture.result ~= "running" then return end
            local ok, failure = pcall(record, dt, isWitness)
            if not ok then
                capture.detail = Sample.detail(failure)
                capture.stop("callback-error")
            end
        end

        connection = runService.PreRender:Connect(function(dt) collect(dt, false) end)
        -- Keep the cleanup handle even if registration fails partway through.
        unbind = function() runService:UnbindFromRenderStep(binding) end
        runService:BindToRenderStep(binding, priority, function(dt) collect(dt, true) end)
    end

    return capture
end

return Sample
