-- Baseline route shared by the Studio driver and the deterministic test.
local Route = {}

function Route.run(capture, profile, driver)
    local lap = 0

    local function window(name, target)
        local started = capture.elapsed()
        repeat
            lap += 1
            local function mark(phase, cut)
                local stock = driver.stock()
                local x, z = driver.position()
                capture.mark({ lap = lap, window = name, phase = phase, stock = stock, cut = cut, x = x, z = z })
                assert(stock, "owner stock unavailable at " .. phase)
                return stock
            end

            local ready = driver.cutCount()
            local before = mark("approach", ready)
            assert(ready == 0 and before.carried == 0, "lap did not start empty with observed ready soil")
            driver.walk(-18, 0)
            mark("harvest")
            driver.walk(-36, 0)
            mark("harvest_settle")
            driver.wait(0.8)
            local cut = driver.cutCount()
            local loaded = mark("exit", cut)
            assert(cut > 0 and loaded.carried > 0 and loaded.stored == before.stored
                and loaded.revision > before.revision, "missing observed loaded harvest")

            driver.walk(-13.5, 0)
            mark("off_pad")
            driver.wait(0.5)
            local entering = mark("deposit")
            local leftSoilAt = capture.elapsed()
            assert(entering.carried >= loaded.carried and entering.stored == before.stored,
                "owner stock changed unexpectedly before reaching Delivery")

            driver.walk(-13.5, 9)
            mark("deposit_settle")
            driver.wait(1)
            local deposited = mark("hold")
            assert(deposited.carried == 0 and deposited.stored > entering.stored
                and deposited.revision > entering.revision and deposited.action == "deposit",
                "missing observed delivery")
            driver.wait(1)
            local held = mark("return")
            assert(held.revision == deposited.revision and held.carried == 0 and held.stored == deposited.stored,
                "owner stock changed during pad hold")

            driver.walk(-13.5, 0)
            driver.walk(0, 0)
            mark("regrowth")
            -- 20 s from leaving the field is a conservative minimum. Require a
            -- replicated readiness observation too, with a bounded extra wait.
            driver.wait(math.max(0, leftSoilAt + 20 - capture.elapsed()))
            local deadline = capture.elapsed() + 8
            local remaining = driver.cutCount()
            while remaining > 0 and capture.elapsed() < deadline do
                driver.wait(0.5)
                remaining = driver.cutCount()
            end
            mark("lap_end", remaining)
            assert(remaining == 0, "soil did not show readiness before timeout")
        until capture.elapsed() - started >= target
    end

    if profile == "sustained" then window("warmup", 180) end
    window("measured", if profile == "sustained" then 900 else 45)
end

return Route
