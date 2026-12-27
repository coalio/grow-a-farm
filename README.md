# Grow a Farm

A Roblox game written in TypeScript and compiled to Luau with roblox-ts. Flamework connects services, controllers and tagged components. Rojo synchronizes Studio and builds the place. Rokit pins the CLI tools, Wally manages Luau packages and npm manages TypeScript dependencies.

## Getting started

Install Node.js 22.18+ on the 22.x line or Node.js 24 and [Rokit](https://github.com/rojo-rbx/rokit). To build and check a local copy, run

```sh
git clone https://github.com/coalio/grow-a-farm.git
cd grow-a-farm
git switch develop
rokit install
npm ci
npm run dependencies
npm test
npm run build
npm run test:place
```

Install the Rojo plugin in Roblox Studio with `rojo plugin install` (run on the machine where Studio is installed). For live development, use two terminals:

```sh
npm run watch
```

```sh
rojo serve
```

Open a place in Studio and connect it to the Rojo server. The build command produces `dist/grow-a-farm.rbxl`, an openable Roblox place file. Restart the watcher after changes to compiler plugins or configuration. Start a new Play session to load the updated runtime.

## Field and camera

Edit [the field model](world/Field.model.json) to change the ground, spawn and map limits. Rojo maps it to `Workspace.Field`. The inside faces of the walls and the centers of the red lines are at X and Z ±128 studs. Keep grass beyond the walls so the camera sees ground at the corners. Reconnect Rojo after adding a new service mapping.

Press Play to use the [isometric camera](src/client/controllers/camera/isometric-camera.ts). For native orthographic projection in Studio, enable **File → Beta eatures → Orthographic Camera** and restart Studio. [Roblox currently limits orthographic projection to Studio](https://create.roblox.com/docs/workspace/camera). Clients without it keep the same viewing angle in perspective.

### Wheat harvesting

Press Play and follow the straight path from spawn to the gate centered on the east side of the 36 × 36 stud field. The server harvests ripe wheat in range of the hoe every swing. Walk back through the gate and step sideways onto the dashed wheat pad to deposit the entire load. The path itself never deposits wheat. Wheat regrows after 20 seconds. The field is shared. Carried and stored counts are private to each player and last until they leave the server.

[Field dimensions and placement](src/shared/definitions/layout.ts) use world X/Z coordinates. The [server builder](src/server/world/farm.ts) creates the fenced bed, path and delivery area at runtime. The server owns [tool behavior](src/server/domain/tools/farm-tool.ts) and [regrowth](src/server/domain/farming/crop-field.ts). Client presentation renders nearby plants, swings, counts and transfers. Each stack shows up to 18 bundles while the counts continue to increase.

## Project layout

See [the architecture guide](ARCHITECTURE.md#2-runtime-architecture-and-dependency-direction) for the allowed dependencies, a walkthrough of harvesting and examples of how to extend it. The [test guide](tests/README.md) covers automated checks, Studio scenarios and the two-field fixture.

- `src/client/`: client-side TypeScript
- `src/client/first/`: early join scripts mapped only to ReplicatedFirst. Keep them independent of the runtime in ReplicatedStorage.
- `src/server/`: server-side TypeScript
- `src/shared/`: shared TypeScript modules
- `tests/` holds regression tests and Studio fixtures outside the production place
- `Packages/` and `ServerPackages/`: Wally-generated dependencies, not committed
- `out/` and `include/`: generated Luau and roblox-ts runtime, not committed
- `.dev/<task-slug>/`: task history and development artifacts (see [AGENTS.md](AGENTS.md))

Use Wally for Luau packages; declare any required TypeScript interoperability types when adding a Wally dependency. Use npm for the roblox-ts compiler, typings, and TypeScript-specific packages. Commit generated dependency lockfiles, not installed package directories.

## Git workflow

- `master` represents the latest release.
- `develop` is the integration branch for ongoing work.
- Create `feat/<slug>`, `fix/<slug>`, or another appropriately named task branch from `develop`; open a pull request back into `develop`.
- Every commit and PR title must follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/), e.g. `feat(ui): add inventory panel`. Use a conventional subject even for a merge commit.
- Release by merging `develop` into `master` with a conventional merge subject, then create a semantic version tag on that release commit (e.g. `v1.0.0`). GitHub Actions builds and attaches the `.rbxl` file to the GitHub Release.

The committed Git hooks are installed by `npm ci` or `npm install` in a Git checkout. The independent commit validation workflow checks pushed commits, PR commits, and PR titles. Configure required status checks and PR-only changes on `master` and `develop` in GitHub repository settings; for push-time rejection of nonconforming commit messages on every branch, use a commit-message metadata ruleset if available on the repository's GitHub plan. Ready-to-apply ruleset payloads and instructions are in [the project setup artifacts](.dev/project-setup/artifacts/README.md). See [the setup task record](.dev/project-setup/summary.md) for what is verified and what remains.

## Agent instructions

Read [AGENTS.md](AGENTS.md) and the [architecture contract](ARCHITECTURE.md) before changing the project. The architecture defines server authority, client projections, mobile/tablet UX, asset processing, performance targets, and the mandatory stop-hook review contract.
