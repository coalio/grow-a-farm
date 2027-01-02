# Farm regression tests

## Automated checks

Install the [project tools](../README.md#getting-started) first. Run these commands from the repository root in the same order as the build and release workflows.

```sh
npm test
npm run build
npm run test:place
```

- `npm test` runs `check:architecture` (dependency-cruiser and ESLint) and `test:unit` (roblox-ts and Lunit with Lune). Put deterministic domain, service, codec and mirror tests in [unit](unit/). The dedicated [test project](../unit.project.json) compiles tests and their dependencies into `dist/unit` with a separate runtime and cache.
- `npm run build` compiles the game with the Flamework transformer. The production Rojo project omits Lunit and all test outputs.
- `npm run test:place` opens the serialized `dist/grow-a-farm.rbxl` with Lune. It checks the loading, server and client entry points, framework packages and exclusion of test code.

## Studio checks

Open a disposable local copy of the built place without Rojo sync. Run each Luau file as a complete snippet in the corresponding Studio Command Bar context or with the Studio execution tool. The suffix selects **Client** or **Server** during Play, or **Edit** with Play stopped. A failed assertion or timeout needs investigation. These scenarios require the engine and run separately from CI.

### One field

Start a fresh Play session. Keep the avatar at spawn until the scripted walk. Use normal motion settings for the animation assertions.

1. Run [join](studio/join.client.luau) on the client. Check the empty private snapshot, camera framing, custom shadow, orientation and absence of transient effects. [Assignment](integration/assignment.client.luau) reorders local assignment and stock values, then restores both. [Mirror](integration/mirror.client.luau) exercises coalesced and stale revisions on a separate attribute source.
2. Run [domain](integration/domain.server.luau) and [fence](studio/fence.server.luau) on the server. These exercise the compiled modules and check the physical approach, gate and collisions.
3. Run [harvest](studio/harvest.client.luau) on the client to walk to the field center. It checks swing, transfer, carry cap and exact quantity. Run [deposit](studio/deposit.client.luau) next. It checks that leaving by the gate keeps the load and stepping onto the pad moves it once.
4. Run [remount](studio/remount.client.luau) with stored inventory. It detaches and reattaches the local soil and pad three times. Reset the character and check that the stored count survives. Run [audio](studio/audio.client.luau) once the approach has regrown, at least 20 seconds after harvesting. It checks both sounds during another round trip.
5. Stop Play. Run [two players](integration/two-players.edit.luau) in Edit. It installs temporary test scripts, starts a two-client Studio test, compares the two private projections to the server and checks that the total equals the number of distinct harvested cells. The test remote exists only in the test session. Discard the local copy if Studio interrupts the cleanup.

### Two fields

Run `npm run build:fixture` and open `dist/farm-multi.rbxl` separately. The [fixture builder](integration/build-fields.luau) wraps the layout in a copy of the production place to add a 5×3 field named North. Players stay assigned to Crops. Run join, harvest, [multiple fields](integration/multiple-fields.client.luau) and deposit in that order. The second pad must hide private counts. Removing either soil must leave the other renderer intact. The unit tests exercise six independent assignments and reject harvesting or depositing at another field.

### Comparing runs

Use the [one-field baseline protocol](studio/BASELINE.md) for client render callback diagnostics across complete laps, including settle and regrowth. Harvest still reports timing and scene geometry for its standalone correctness check. Run that check in a separate fresh session from the baseline. The baseline guide includes an offline log clipping model and a separate live cancellation proof. Keep the probe out of the completed ON and OFF controls, and verify each export against its own client disk range.

Use the [one-field resource companion](studio/resource/README.md) in its own fresh Play session for bounded client and server resource sampling.

Repeat the walk on phone and tablet presets. Check gate and marker visibility around the thumbstick, the carry count when turning and the stored count after deposit. Scripted movement, local detach and desktop timing leave real touch, memory-driven streaming, poor connections and sustained device performance for [device validation](../ARCHITECTURE.md#8-profiling-testing-and-release-verification).
