# Task: architecture

## Objective

Research Roblox engineering best practices and establish an enforceable architecture contract for Grow a Farm, emphasizing server authority, low-end mobile/tablet usability, rendering efficiency, build-time asset optimization, and architecture review.

## Scope and decisions

- Root `ARCHITECTURE.md` is the normative architecture contract. Requirements for systems that do not yet exist apply when implemented; the document is not a claim of runtime implementation.
- Adopt clear layered server/client/shared boundaries: client sends intent, server validates and applies domain rules, client receives an authorized state projection.
- Define persistence, concurrency, lifecycle, input, responsive/mobile UX, accessibility, streaming, rendering, CPU/network/memory, profiling, testing and release gates.
- Set initial project performance goals (budget phone ~30 FPS with p95 frame time at or below 33.3 ms; stronger-device target 60 FPS), provisional touch/legibility guidelines, and a regression measurement protocol. Exact baseline phone/tablet hardware and scene-specific memory/draw/triangle budgets are still TBD and require measurement.
- Use asset reuse/engine instancing first. Require genuine, opt-in batching of eligible static geometry only when measured beneficial. Grouping Models is not equivalent to geometry batching. Lune will process serialized files and substitute validated pre-baked assets; it is not a mesh baker or Roblox renderer.
- Require a pinned, deterministic Lune stage with distinct raw/final files, auditable candidate report, structural/semantic validation, fixture-based tests and real-device acceptance before the first gameplay/world-content release. Its implementation is a follow-up engineering task.
- Section 9 instructs the existing Codex architecture reviewer to read the current architecture, inspect real diffs, explicitly analyze performance and propose/evaluate alternatives for runtime/content changes. Update AGENTS.md and README to make the architecture discoverable and mandatory.
- No game runtime code, build behavior or dependency versions were changed in this docs-only task.

## Research

Official Creator Hub, roblox-ts, and Lune documentation is linked in ARCHITECTURE.md. Focused source takeaways and project-specific qualifications are in `artifacts/research-notes.md`.

## Validation and follow-up

- Confirmed the repository's existing project mapping, package scripts and AGENTS.md from develop before writing the contract.
- Reviewed the contract for consistency with current project structure, Roblox's server/security model, engine instancing behavior, streaming, mobile controls/safe areas, and Lune's actual place/model APIs.
- Documentation does not itself enforce architecture at runtime. No runtime performance benchmark was applicable to this documentation-only change.
- WSL access was denied; the existing local Codex stop-hook configuration could not be read, modified or executed. Repo-side instructions establish what the hook reviewer must do. Verify its actual prompt passes the current repository architecture and active task/diff, and test on a subsequent implementation task.
- Follow-up: select real budget Android phone/tablet baselines, define initial worst-case farm scene/cardinality as the feature design evolves, add explicit streaming configuration, implement the Lune build stage plus tests, and establish reproducible profiling fixtures before release.
