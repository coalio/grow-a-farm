# Synchronize Grow a Farm with Roblox Studio

## Objective and scope

Build the local project, start Rojo live synchronization, and verify that changes made in the WSL checkout reach Windows Roblox Studio. Use the generated farm place in a separate Studio window so the existing unsaved `Place1` can stay open. This task is for local development.

## Work completed

- Created `chore/sync-roblox-studio` from the clean `develop` checkout.
- Installed Rokit 1.2.0, trusted the two tools in `rokit.toml`, and installed the pinned Rojo 7.8.1 and Wally 0.3.2. An initial `npm ci` failed because Wally was missing. It succeeded after the toolchain was installed.
- Built `dist/grow-a-farm.rbxl` and opened it from WSL in a separate Windows Studio process.
- Installed the matching local Rojo Studio plugin. The Windows Rojo installer could not find Studio through its registry lookup. Providing `ROBLOX_STUDIO_PATH` for the running Studio version resolved it. Reopened only the generated place after installation, using the user's approval for desktop control to dismiss the generated window's save prompt.
- Started transient WSL user services `grow-a-farm-rojo.service` and `grow-a-farm-compiler.service`. The server listens on `127.0.0.1:34872`, and the compiler runs `npm run watch`.
- Connected the Rojo plugin to `localhost:34872` in `grow-a-farm.rbxl`. The original `Place1` remained open in its own window.

## Verified results

- `npm ci` and `npm run build` passed. The compiler watch reported zero errors, and both user services were active at handoff.
- Windows `curl.exe` received HTTP 200 from the Rojo endpoint forwarded from WSL over localhost.
- Studio showed the `grow-a-farm` Rojo session as connected. Its edit tree contained `ServerScriptService.TS.main`, `StarterPlayer.StarterPlayerScripts.TS.main`, and `ReplicatedStorage.TS.config` with the expected classes.
- A temporary TypeScript module appeared at `ReplicatedStorage.TS.studioSyncProbeavBTYi` with the expected compiled source. Removing the temporary source also removed the module from Studio and the compiler output. The Rojo session remained connected.
- The Studio place is local and unpublished. The checked-in game is an initialization scaffold, with no farm scene configured.

## Repository changes and handoff

The only repository change is this task record, which has no runtime or performance impact. The artifact directory was created for task use. The generated place file and installed dependencies are ignored. No commits or deployments were made.

The requested local synchronization is complete. The two transient services were left running for the current WSL session. If WSL is restarted, run `npm run watch` and `npm run serve` from the repository and reconnect the Studio Rojo panel to `localhost:34872`.
