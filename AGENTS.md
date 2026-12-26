# Agent instructions

## Task records (required)

Every task must have a unique, descriptive kebab-case slug, assigned before work begins.

1. Create or reuse `.dev/<slug>/` for that task. Use the same slug throughout the task, including follow-up sessions.
2. Create and maintain `.dev/<slug>/summary.md`. Record the objective, scope, decisions, implementation performed, files changed, validation/results, blockers, and remaining work. Update it as work progresses so another developer or agent can resume from the record. Explicitly distinguish verified results from assumptions.
3. Create `.dev/<slug>/artifacts/`. Store task-specific scripts, JSON, fixtures, experiments, exports, logs, or other development artifacts there. Never commit credentials, secrets, sensitive data, or unnecessary generated binaries.
4. Add other Markdown documents within the same task directory when useful (e.g. research, architecture notes, implementation plans, or troubleshooting notes).
5. Keep the task record with its code changes. Do not silently create another folder for continued work on the same task.

The current task record is the authoritative place for task-specific context. Read it before resuming work and update it before handing off or finishing.

## Mandatory architecture and performance review

- Read [ARCHITECTURE.md](ARCHITECTURE.md) before designing or changing a feature. Its MUST requirements govern all code, content, build and UI changes.
- The Codex stop-hook architecture reviewer MUST read the current repository's `ARCHITECTURE.md` and `AGENTS.md`, the active task summary, and the actual diff plus relevant call/data paths. It must follow the reviewer contract in section 9 of ARCHITECTURE.md.
- Every runtime/content review MUST explicitly assess performance and suggest viable alternatives or optimizations with tradeoffs, focusing on budget phones and tablets. Record a no-runtime-impact rationale for documentation-only changes.
- Fix blocking findings and repeat the review before declaring work complete. If a required hook, benchmark or real-device test cannot run, record that accurately in the task summary; do not claim an unexecuted check passed.
- Do not bypass the stop hook or modify architecture rules solely to get a passing review. Request owner approval for material exceptions or policy changes.

## Toolchain and source layout

- Write production game code in strict TypeScript under `src/`; roblox-ts compiles it to Luau in `out/`.
- Put authoritative server code in `src/server/`, client code in `src/client/`, and reusable modules in `src/shared/`. Do not put secrets or authoritative server logic in replicated modules.
- Use Wally to manage Roblox/Luau dependencies in `wally.toml`; use npm only for the roblox-ts/TypeScript toolchain, typings, and TypeScript dependencies that need npm integration. Commit dependency lockfiles.
- Manage pinned CLI versions through Rokit (`rokit.toml`). Use Rojo (`default.project.json`) to synchronize with Studio and build the place.
- Do not edit generated Luau, dependency directories, or built place files manually; change source or configuration and regenerate.
- Run the relevant validation and build commands before handing off changes, and record the results in the task summary.

## Branches, commits, and releases

- `master`: latest release only; never develop features here.
- `develop`: integration branch for ongoing work.
- Create a topic branch from `develop` for each task, e.g. `feat/ui`, `fix/inventory`, or `chore/project-setup`. Merge completed work back into `develop` through a pull request.
- Use Conventional Commits for every commit, including merge commits and PR titles. Examples: `feat(ui): add inventory panel`, `fix(server): validate crop ownership`, `chore: update toolchain`. Use a conventional merge subject when releasing.
- Never bypass the commit hooks or required CI checks. If a commit fails validation, correct the message.
- Release by merging the approved state of `develop` into `master`, tagging the release commit with `vMAJOR.MINOR.PATCH`, and letting the release workflow publish the built `.rbxl` asset. Use `.rbxm` only for a standalone model project, not for the game place.
- Keep commit validation and release publication in independent workflows.

## Design

Everything must be aligned to the isometric world grid and run diagonally.
