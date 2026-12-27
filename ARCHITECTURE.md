# Grow a Farm Architecture

## 1. Scope and design principles

This document is the normative architectural contract for Grow a Farm. Read it before designing or implementing a feature. Changes must preserve it unless an explicit, justified architecture change is reviewed and accepted.

**MUST** indicates a requirement. **SHOULD** indicates a recommended default that can be departed from with a recorded reason. **MAY** indicates an optional technique. Requirements for systems that do not exist yet apply when those systems are introduced; this document is not proof that a system is already implemented.

Priorities, in order:

1. Correct and secure game state, with the server as the authority.
2. Playability on inexpensive phones and tablets, including during network latency and under load.
3. Clear, responsive, accessible, touch-first interaction.
4. Maintainable, testable, modular code and reproducible builds.
5. Visual richness where it fits the measured device budget.

No feature is complete merely because it functions on a powerful development PC. Mobile performance is a design constraint, not a late optimization pass. Assess correctness, accessibility, performance, and ownership together.

### Current implementation versus target architecture

The playable map has one shared wheat field. The server assigns each player a field, validates movement, harvests crops and deposits inventory. Clients render streamed fields and private quantities. Strict TypeScript compiles through roblox-ts and the Flamework transformer. Rojo builds the place. Wally manages Luau packages, npm manages TypeScript dependencies and Rokit pins the command-line tools.

Automated tests use Lunit and Lune. Persistence, client-submitted gameplay commands and the asset optimization stage in section 7 remain future work. Introduce those systems only when needed and keep the release gates below.

The game is a Roblox place (`.rbxl`). A standalone reusable model would be an `.rbxm`. A model file is not a substitute for an entire game place.

## 2. Runtime architecture and dependency direction

**Organize by runtime, then layer, then feature.** For example, farming rules live in `server/domain/farming` and farming workflows live in `server/services/farming`. A module should have one reason to change. Keep an entity's state on the entity, an instance's resources on its component, and coordination in a service or controller.

### 2.1 Source organization and allowed dependencies

Paths below are relative to `src/`. Read the last column as the allowed direction of imports within the game. Modules may use peers in the same layer through their public interfaces. Keep the graph acyclic. Add a directory only when there is code for it.

| Layer | Responsibility | May depend on |
|---|---|---|
| `server/domain` | Crop rules, movement, tools and item ledgers | Domain, public types, definitions and math |
| `server/services` | Assignments, authorization, application transactions | Domain, application services, public definitions and math |
| `server/infrastructure` | Player and character lifecycle, clock, scheduler and platform adapters | Public services, network and world adapters |
| `server/network` | Projection delivery and future validated request routing | Contracts, definitions and public service APIs |
| `server/world` | Physical construction, collision, tags and placement | Shared geometry, math, definitions and field metadata keys |
| `client/controllers` | Coordinate input, camera, mirrors, effects and views | Client gateways, state, presentation, UI and public definitions |
| `client/components` | Attach one behavior per tagged instance and release it on removal | Controllers, gateways, state, presentation, UI and public metadata |
| `client/network` | Subscribe, read, decode and validate | Shared contracts and public definitions |
| `client/state` | Reconcile revisions, retain projections and expose selectors | Shared value contracts, definitions and math |
| `client/presentation` | Render models, sound and motion from supplied values | UI primitives, geometry, math and public types |
| `client/ui` | Reusable labels, markers, layout and interaction feedback | UI primitives and public types |
| `shared/definitions`, `shared/math` | Public catalogs, layout and grid calculations | Other portable definitions and math |
| `shared/contracts` | Serializable projections, keys, codecs and validators | Public definitions and portable math |
| `shared/geometry` | Instance-building helpers for both runtimes | Engine datatypes and public definitions |

**Composition roots.** The server and client entry points register their own Flamework paths and ignite once. The client also starts the camera and contact shadow. The independent `client/first` loading script runs from ReplicatedFirst before the ordinary runtime arrives. It MUST remain self-contained.

**Framework boundary.** Use [Flamework constructor injection](https://flamework.fireboltofdeath.dev/docs/guides/dependencies/) for dependencies between managed classes. Avoid global lookups with `Dependency<T>()`. Flamework services and controllers are singletons. Create ordinary TypeScript instances for individual players, fields and inventories. Keep constructors free of asynchronous startup work. [OnStart callbacks can overlap](https://flamework.fireboltofdeath.dev/docs/guides/lifecycle-events/), so accept either registration order and read current state upon attachment.

### 2.2 Dependency rules

- Server transport calls application services, which execute domain logic and use repository/adapter interfaces. Transport handlers MUST NOT perform game transactions or directly access a DataStore.
- Domain logic MUST remain independent of Flamework, live Roblox services, transport and UI. It SHOULD be deterministic and independently testable. Always accept explicit clock/random inputs when behavior depends on them. A service owns the coordination of a transaction, including validation and state mutation. Avoid circular dependencies, implicit globals, and service locators scattered throughout features.
- Infrastructure adapts Roblox APIs. It MUST NOT decide prices, rewards, permissions, ownership, growth outcomes, or other policy.
- Client UI renders derived state and emits user intentions via controllers. Views MUST NOT call gameplay remotes directly or mutate the authoritative mirror; they MAY manage local presentation concerns such as focus, scroll position, modal state, and animation.
- Client controllers use an explicit gateway and state projections. Do not duplicate network logic (or retry policy) in each screen.
- Both runtimes MAY import shared contracts and truly shared pure utilities. Server code MUST NOT import client modules; client code MUST NOT import server-only modules. A shared module MUST NOT assume access to server-only services.
- `ReplicatedStorage` and all client-visible code/data are public to a hostile client. Never place secrets, unreleased/private data, administrative rules, trusted prices, authorization logic as the sole implementation, database access, or private player state in that container. Shared public price displays or forecasting functions are permitted; the server independently determines the actual transaction.
- Depend on narrow, typed interfaces across module boundaries; minimize mutable exported objects and undocumented side effects. Production code is strict TypeScript. Avoid `any`, unchecked casts, and unhandled promises/tasks at trust boundaries.
- No giant central "game manager" that owns unrelated responsibilities. Establish one owner and lifecycle for each service. Extract abstractions when they solve demonstrated duplication or lifecycle issues, not merely to add layers.

### 2.3 How harvesting works

```text
Player lifecycle and position samples
    FarmRuntime → FarmService → FieldRegistry → HarvestSession
                                                   ├─ Farmer and tool
                                                   ├─ CropField and Grid
                                                   └─ ItemStock
    FarmProjection receives the resulting change
        ├─ Public soil flags → FieldComponent → FieldRenderer
        └─ Private stock → gateway → StockMirror → InventoryController
                                                      ├─ carried and stored stacks
                                                      ├─ swing and sound
                                                      └─ assigned DeliveryComponent
```

1. **Assign once.** `FarmService.join` chooses a field from the world layout. Today every player gets the first field. `FieldRegistry` creates one `CropField` per unique ID and one `HarvestSession` per user ID. Joining twice returns the same assignment. A different assignment requires release first. The client never chooses the target.
2. **Sample and mutate.** One server heartbeat checks due regrowth and samples live characters at most 10 times per second. `HarvestSession.sample(position, now)` can only address its assigned field. `Farmer` checks travel, altitude, tool and cooldown. The bed owns cell claims and deadlines. The session credits successful cuts or deposits the carried quantity on the assigned pad. These mutations do not yield. Inventory tracks the player's item totals independently of cell identity. Respawning resets travel history and preserves inventory. Leaving releases the session.
3. **Project.** Public cut state is scoped by the soil instance and zero-based cell index. The server sets `FieldId` on each tagged soil and pad. The owner's PlayerGui receives `AssignedFieldId` and `FarmStockV1_<item>`. The latter atomically replaces revision, carried amount, stored amount, action and optional visual origin indices. Drop origin hints if they would exceed 256 bytes. A missing GUI does not suspend simulation. A replacement GUI gets a fresh snapshot.
4. **Reconcile.** Subscribe before reading the assignment and then subscribe before reading that item's stock. This handles either arrival order. Validate hints against the assigned grid. Ignore malformed, stale and duplicate revisions. Every valid stock value replaces the complete totals, so gaps can recover immediately. Only a contiguous live change may trigger a sound or motion. A first observation, snapshot or gap updates quantities silently. A future delta protocol must meet section 3.3.
5. **Render.** Use [tagged Flamework components](https://flamework.fireboltofdeath.dev/docs/additional-modules/components/configuration/) for `CropSoil` and `CropDelivery`. Each watches its own ID and cleans up subscriptions, queued work, models and effects on removal. Only the assigned marker displays the private count. Remounting restores it from the mirror. Unloading a view cannot delete server state or another field's visuals.

**Performance ownership.** Server work per pass scales with fields, outstanding cut cells and live players. A swing checks a local bounding rectangle of at most 16 candidates at the current radius and spacing. The client checks visible patches on camera or membership changes at up to 5 Hz. A single scheduler across all fields adds and retires up to three 3×3 patches each per heartbeat. It caps falls at 24. Flights and each visible stack are capped at 18. Numeric inventory is independent of those presentation limits. Profile larger layouts before increasing these budgets.

### 2.4 Extending the game

- **Add another field.** Append a unique `FieldDefinition` to [the layout](src/shared/definitions/layout.ts). Set its X/Z center, dimensions, spacing, east gate, approach length and separate pad. Keep the geometry on the isometric grid without overlapping interaction zones. Choose who receives the ID in `FarmService.join`. Exercise [the two-field fixture](tests/integration/build-fields.luau) and test access from both sides. The world builder, grid math, renderer and inventory consume parameters.
- **Add a compatible crop.** Register its public item, crop and tool IDs in the definitions. Supply its server tool requirement and regrowth duration in the crop rule catalog. Register plant, bundle and icon factories in [the presentation catalog](src/client/presentation/crops/catalog.ts). Select it in the layout. A different growth mechanic gets a domain rule and tests. Keep crop-specific branches out of gateways, controllers and visibility calculations.
- **Add an action.** Define the intent and result in shared contracts. Route client input through a controller and gateway. Validate and rate-limit the request on the server, call a service and publish only the permitted projection. Automatic harvesting currently needs no inbound remote.

## 3. Authority, networking, and replication

### 3.1 The server is authoritative

The server is the source of truth for economy, inventory, crop lifecycle, plot ownership, progression, unlocks, transactions, rewards, permissions, persistent data, and every state transition with a gameplay consequence.

For client-initiated actions the client sends **intent**. For example, a future explicit harvest command identifies a plot/crop and its request ID. The server resolves the actual entity, verifies that the player is permitted to harvest it, determines readiness from the server's time and domain state, computes rewards, atomically applies changes, and returns the authorized result. Do not accept a client-provided reward amount, price, balance, cooldown completion, ownership flag, growth timestamp, or purported new canonical state.

The client receives a **mirror**, not ownership of authoritative state. A mirror is a minimal, authorized projection of relevant state, not a serialization of the entire server memory. A player's personal inventory and other private projections MUST be sent only to that player; public world representations MAY be replicated to the relevant players. Use server-created Workspace instances for shared physical presence where appropriate, but do not infer permission or canonical gameplay state from a client-side instance.

The client MAY predict or animate reversible visual effects (e.g. a pending harvest highlight), and Roblox may simulate client-owned character/part physics. Neither is proof of success. Reconcile predictions with server outcomes. Never award gameplay benefits or commit purchases locally. Critical physics-dependent interactions MUST account for network ownership and be validated on the server; use anchored or server-owned critical assemblies where appropriate. Do not turn all world physics server-owned blindly: profile latency and server load.

### 3.2 Remote contracts and security

- Define a narrow, versioned contract for each action or coherent event family. Use stable IDs, bounded primitive DTOs, explicit enums, and structured result/error codes. TypeScript types disappear at runtime; **validate remote payloads at runtime on the server**.
- Derive the caller from the engine-provided `Player`, never from an identity provided by the client. Validate types, shape, length, allowed values, finite numeric ranges (including NaN/infinity), ownership, authorization, game state, cooldowns, distance and role where applicable. Validate referenced IDs against server-owned registries. Do not let a client specify an arbitrary Instance, path, code to execute, or data to delete.
- Rate-limit each expensive or abusable remote per player and action. Client-side debounce is UX only. Bound request sizes, queues, expensive lookups, and retry frequency. Reject cheaply before performing expensive work. Clean up rate-limit state on disconnect.
- Apply invariants and balance checks inside the authoritative mutation, not only before an operation that yields. Protect against repeated commands, duplicate reward claims, stale state, and concurrent actions. Use scoped serialization/atomic state transitions as needed; never yield mid-mutation without a concurrency strategy.
- Commands with meaningful consequences MUST have an idempotency strategy, e.g. scoped request IDs and deduplication where retries are supported. Do not blindly replay a successful economic operation after a lost response.
- Prefer asynchronous reliable `RemoteEvent` request/result messages for normal state mutations. `RemoteFunction` is appropriate for bounded request/response only when yielding has a clear cost and failure strategy. Avoid server-to-client synchronous invocation for important workflows; an unresponsive client must not block authoritative operations.
- `UnreliableRemoteEvent` is reserved for ephemeral, loss-tolerant updates (e.g. optional cosmetic effects); never make it the sole channel for transactions, inventory, authoritative snapshots, or required ordered changes.
- Do not relay arbitrary client messages to other players. The server decides audience, permitted content, and frequency. Use targeted `FireClient` for private state; do not broadcast an entire projection because it is convenient.
- Do not trust proximity prompts, click detectors, touch events, client physics positions, or UI-disabled states as authorization. Validate the underlying action on the server.

### 3.3 Mirror synchronization

For custom state replication, provide:

1. An initial authorized snapshot with an explicit schema/projection version and monotonic revision for the relevant stream.
2. Incremental changes after that revision, with sufficiently small bounded payloads. Apply only valid expected revisions; discard duplicates/stale changes. A detected gap, invalid patch, or incompatible version triggers a bounded resynchronization.
3. A way to correlate request outcomes, including rejection, with pending UI state. Surface clear errors; retries must respect idempotency and be bounded.
4. A loading/reconnect/reset lifecycle; unsubscribe and clear stale per-player state when the session ends. Make initial subscription and snapshot acquisition race-safe so updates cannot be lost during initialization.

Use engine replication for physical instances and simple replicated public properties when beneficial. Avoid implementing unnecessary parallel protocols for data the engine already supplies. Still account for streaming, delayed arrival, and the fact that the server might not replicate every entity to a client.

Do not send a full inventory/world state every render frame or poll the server constantly to update timers. Send compact changes when authorized state changes, scope observers and batch related changes where measured useful. Use server timestamps with a synchronized display clock (e.g. a supported server-time estimate) for countdown presentation. Only the server determines whether a timed action is valid. A client clock is never trusted for economic outcomes.

## 4. Persistence and lifecycle

- Persistent data access is server-only. Introduce a repository layer that exposes domain-specific read/write operations and isolates DataStoreService and serialization concerns.
- Maintain validated, versioned, bounded persistent schemas and explicit migration paths. Avoid storing large hierarchies of instances or client-supplied state. Persist stable IDs and values, not ephemeral Instance references.
- Load a player's data once per session into authoritative server memory. Do not write a DataStore on every UI change, crop tick, or ordinary mutation. Track dirty state and save at bounded, staggered intervals, on departure, and during shutdown as appropriate.
- Use protected calls, bounded backoff with jitter, request-budget awareness, and metrics for DataStore failures. Prefer `UpdateAsync` where atomic read/modify/write is necessary; callbacks must not yield or have unintended side effects since they may run again.
- Prevent simultaneous sessions or concurrent writes from overwriting newer data. Adopt a proven session-locking/concurrency design when persistence is added; ensure safe lock release/recovery on failure or shutdown. Do not replace a failed load with an apparently empty save that destroys existing progress.
- Transactions that can be retried (e.g. purchases if introduced) require durable deduplication/receipt handling and consistent updates. Never mark a reward or purchase as granted solely from a client signal.
- Store timestamps and compact logical progress where possible. Crop growth or cooldowns SHOULD be derived from authoritative server timestamps and relevant state, rather than a persistent tick per entity. Offline progression rules, if any, are product decisions enforced server-side, with caps and validation as needed.
- Each long-lived system owns and cleans up its connections, tasks, observers, timers, temporary instances and per-player tables. Tie cleanup to player removal, component removal, character replacement, UI unmount and service shutdown. Cleanup must be safe to run more than once.
- Never block startup on arbitrary remote calls or require the entire map or all assets to load before basic play. Expose the minimum readiness state and load optional content progressively. Use bounded waits with error handling where a dependency might be missing.

## 5. Mobile and tablet UX: touch-first, adaptive, accessible

Mobile and tablet are the primary acceptance platforms. Desktop and supported gamepad inputs must remain functional, but desktop-first controls that are merely scaled down violate this architecture.

### 5.1 Responsive layout and safe areas

- Use a common design-token system for spacing, color, typography, sizing, states, motion and component behavior. Keep design tokens in client UI modules; use Roblox UI styling/tokens where supported and beneficial. Avoid repeating magic layout constants across screens.
- Build layouts from viewport and safe-area constraints, not the assumption of a specific phone resolution. Use appropriate `UDim2` scale/offset combinations, anchors, `UIListLayout` / `UIGridLayout`, padding, size/aspect constraints and automatic sizing. Use local viewport or supported display-size categories, not unreliable device-name heuristics.
- Adapt layout, not just overall scale: compact phones may use a single column, focused sheets and collapsible panels; tablets can show more columns or split panes up to sensible maximum widths. Keep essential actions in reach and maintain hierarchy on larger screens. A tablet is not a stretched phone.
- Interactive/important `ScreenGui` elements MUST respect device and Roblox core UI safe areas (`ScreenInsets = CoreUISafeInsets` is the default choice). Only decorative, noninteractive backgrounds may intentionally bleed behind insets. Don't opt out of safe areas merely to achieve edge-to-edge visuals.
- Reserve space for the engine thumbstick, jump button, top bar, camera gestures, safe-area notches and device navigation. Position frequently used controls relative to comfortable thumb zones; verify on phones **and** tablets because physical reach differs. Do not cover movement or camera control with gameplay overlays.
- Keep essential HUD information visible without dominating the world view. Show contextual tools/details only when relevant. Avoid stacking full-screen modals or blocking ordinary movement during passive displays.
- Support the orientations that the experience enables. The initial default is landscape (consistent with Roblox's default), including both landscape directions. Test rotation, aspect-ratio changes, split-size changes where relevant and notches. If portrait is enabled later, provide a deliberate portrait layout and test all screens; do not assume a landscape design rotated is usable.
- Inventory/shop/crop lists MUST remain navigable at maximum intended item counts. Use scrolling, wrapping, pagination or windowed/recycled rendering if measured necessary; do not fit growing lists by shrinking controls to illegibility.

### 5.2 Inputs and interaction

- Define gameplay actions independently of hardware. Prefer Roblox's Input Action System for action bindings; use a focused input abstraction and supported APIs where necessary. Respond to `UserInputService.PreferredInput` (and preferred action bindings where available), not just `TouchEnabled`; users may attach a controller or keyboard to a tablet.
- Primary actions must have a touch affordance. No workflow may require right-click, hover, tiny drag handles, keyboard shortcuts, or pixel-perfect clicking. Use cross-input GUI activation (e.g. `GuiButton.Activated`) and accessible gamepad navigation where supported.
- Avoid gesture conflicts: tapping a UI button must not also trigger farming/world interaction; scrolling must not accidentally harvest; drag/pinch used for camera interactions must not become unintended commands. A gesture-only action requires a discoverable accessible alternative.
- Use meaningful pressed, selected, disabled, pending, success and error states. Provide immediate local feedback on touch, but final success reflects the authoritative result. Prevent accidental repeated submissions locally and enforce security/rate limits on the server.
- Important irreversible actions require appropriate confirmation, not arbitrary extra taps for common reversible play. Recovery from slow or failed requests must be understandable. Keep the interface responsive and show useful loading states rather than locking the whole HUD.
- Project starting guideline: primary interactive touch targets should be at least 48 x 48 logical Roblox UI offset units at normal scale, with sufficient separation (initial guideline: 8 units). These are project heuristics, not Roblox guarantees or physical measurements. Validate final rendered hit areas and physical thumb reach after scaling on real devices; increase targets where necessary. Never shrink a critical target to preserve a desktop layout.

### 5.3 Legibility and accessibility

- Use clear, concise labels, familiar icons with labels where meaning isn't obvious, and readable type. Initial text guideline is at least 16 offset units for ordinary primary text at normal scale with appropriate size constraints and stronger hierarchy for important values. Validate actual legibility on a small phone and larger tablet; do not rely on a fixed pixel size alone.
- Respect player text-size, transparency and reduced-motion preferences where the applicable APIs/UI system expose them. Avoid text clipping at larger sizes; allow wrapping or sufficient container growth. Test long strings and localization rather than hard-coding column widths around English.
- Use sufficient contrast (initial project target: 4.5:1 for ordinary text, 3:1 for large text/important visual controls where applicable). Do not communicate crop readiness, errors, rarity, focus or selection by color alone; use text/icons/shapes as cues. Use patterns or other distinguishing indicators when useful.
- Avoid unnecessary screen shake, flashes, animation and distracting motion. Honor reduced motion preferences and provide equivalent non-motion feedback. Core gameplay must remain usable with optional effects disabled.
- Provide clear progress feedback, readable focus states, close/back actions, and menus that do not trap input. Keep the actionable part of a screen visible when a touch keyboard appears.

### 5.4 UI performance

- UI reads selectors/projections and reacts to changes. Bind only the state actually used by a view, and update changed rows/regions instead of rebuilding every component on each unrelated event.
- Avoid per-frame polling, recurring tweens/heavy animations for every cell, constantly changing layout trees, repeated expensive text measurement, deep transparent overlays, and needless full-screen blur. If continuous visuals are needed, cap their work and suspend it when hidden.
- Bound the number of live UI instances for large datasets; virtualize/recycle or paginate as needed after evaluating complexity. Release hidden screens and subscriptions when appropriate, retain only cheap useful state, and cancel abandoned transitions.
- Keep image sizes and unique texture count appropriate to actual display size; reuse visual assets. Avoid excessive `ViewportFrame` previews or render them only while visible after measurement. A giant texture atlas is not automatically efficient; consider memory and reuse.
- Validate lists and transitions at scale on the baseline phone. Never trade obvious input delay, frame stability or readable touch targets for unnecessary decoration.

## 6. Performance is an engineering requirement

### 6.1 Targets and baseline hardware

Use at least one **physical budget Android phone** as the primary performance baseline (initial selection criterion: low-tier GPU/CPU and approximately 3–4 GB device RAM, within Roblox's supported devices), plus a real tablet and a typical stronger desktop/phone as control devices. Record exact hardware, OS, Roblox version, graphics settings, network, orientation and test revision. The device RAM figure is a class-selection heuristic, not a Roblox memory allowance.

The exact baseline hardware is **TBD**. Select and document it before declaring the game mobile-ready. Studio Device Emulator is required for layout/input coverage but is not evidence of real mobile GPU, memory, battery/thermal, or network performance.

Initial acceptance targets below are project goals, not published Roblox limits. Establish actual scene-specific budgets by measuring representative farm densities and user activity on the selected devices. Revisit the targets if a change is proposed, with measurements and explicit agreement.

| Metric | Initial target / rule |
|---|---|
| Sustained budget-phone client rendering | At least an approximately 30 FPS experience (frame time p95 <= 33.3 ms) during a representative stress scenario; investigate p99 > 50 ms and visible stutters. Do not hide stalls behind average FPS. |
| Stronger hardware | Aim for 60 FPS (16.7 ms frame budget) without sacrificing budget-phone behavior. |
| Client memory | Establish a measured as-built peak/steady-state budget on the baseline device with headroom for Roblox/OS; no crashes, low-memory instability, or sustained unbounded growth on repeated actions. |
| Time to first useful interaction | Initial goal <= 15 s cold join on a documented representative network; measure from start of join until playable UI/world is usable. Measure warm join separately. Do not preload unrelated content to meet a false readiness definition. |
| Server time / replication | Measure server CPU/script/physics time, per-player data rate, remote frequency, payload size, and memory at intended player/plot/entity counts. Bound queues and work; define the budget for the modeled maximum concurrent load. |
| Regression guard | For like-for-like benchmark scenarios, investigate a repeatable >10% regression in an affected metric (frame p95, peak memory, join time, network rate or server processing). Any meaningful degradation at a hard target requires remediation or an approved exception. |

For metrics awaiting a baseline, report TBD with the exact next measurement; do not substitute guessed draw-call/triangle/memory thresholds. Explicitly record whether a test passes the relevant target or remains unverified. Measure long enough to capture sustained thermal/load behavior (initial stress protocol: 15 minutes after warm-up, with at least three comparable runs where feasible). Account for variance, network conditions, and changed content; compare matched baseline and candidate revisions.

### 6.2 CPU, scripting, and simulation

- Prefer event-driven writes and dirty/derived updates to per-frame or polling logic. Use `RunService` callbacks only when genuinely frame-dependent (e.g. camera/presentation), choose the correct phase, and keep the critical path small. Do not put server gameplay rules in render callbacks.
- Bound work by relevant cardinality. State expected player count, plot/crop count, list size, remote frequency and worst-case complexity when designing a feature. Avoid repeated `GetDescendants()`, full Workspace scans, nested loops across unrelated players/entities, instance creation, expensive sorting, and allocations in hot paths. Cache stable lookups and maintain indexes incrementally; invalidate/clean them correctly.
- Do not run a Heartbeat connection, coroutine, timer or server replication update per crop/entity. Prefer one bounded scheduler with time buckets/priority queue, batched due work, or lazy timestamp-derived calculation on relevant events. Choose based on workload and measure. Process large bursts under a defined work budget instead of freezing a frame.
- Defer noncritical work and spread long calculations across appropriate scheduled chunks. A task spawned per item is not a free performance improvement; bound concurrency and backlog. Parallel Luau/Actors MAY be evaluated for suitable expensive independent workloads with thread-safety and synchronization review, not introduced by default.
- Use deterministic invariants and testable pure calculations for expensive domain rules; keep presentation interpolation local without continually sending equivalent state over the network.
- Minimize avoidable allocations, cloning and repeated expensive service calls. Pool objects only if profiling demonstrates allocation/GC problems and reuse doesn't leak or retain excessive memory. Disconnect unused connections and release references.
- Avoid relying on fixed Wait delays for sequencing; react to readiness and explicit state changes. All timers/tasks should have a clear owner and termination/cancellation condition.

### 6.3 World rendering, meshes, texture, and physics

- Reuse canonical mesh and texture asset IDs with compatible materials/SurfaceAppearance so Roblox can instance identical geometry. Import reusable assets once rather than creating separate asset IDs for every placement. Do not duplicate visually identical content just to organize it differently.
- Prefer simple low-poly geometry and built-in materials when appropriate. Use texture resolution suitable for its visible size, reduce unique textures, avoid excessive particles/decals/lights, and limit shadow casting/overdraw for small decorative detail. Use `RenderFidelity`/LOD settings appropriate to the object; do not request precise rendering everywhere.
- Keep partial transparency and transparent layering sparse; test scenes with overlapping foliage, particles and UI. Cosmetic particles, animations and effects must have caps, visibility/distance-based lifecycle and low-cost options. Follow engine quality scaling; do not assume a fixed render distance or override platform scaling based on saved quality-setting values.
- Static scenery should be anchored. Decorative geometry should not participate in collisions, touch events or queries unless needed; set `CanCollide`, `CanTouch`, and `CanQuery` according to the semantics, and choose simple collision proxies/fidelities when possible. Verify interactions, raycasts, pathing and collision separately from appearance. Avoid unnecessary constraints, moving assemblies, high-fidelity collision meshes, and physics simulation on purely visual objects.
- Keep important interactable objects (e.g. individual crops or a plot boundary) logically distinct and independently addressable. Presentation may be optimized without flattening domain identities or making an action ambiguous.
- Use the engine's distance/occlusion culling, appropriate LOD, instancing, and streaming before adding custom runtime culling or bespoke rendering work. If considering custom techniques, show why the built-in path does not meet the target.

### 6.4 Streaming and client working set

- Explicitly configure and verify `Workspace.StreamingEnabled` in the place/project configuration before substantial world content is shipped; it is not a runtime script toggle. Choose streaming radii and per-model policies from real measurements, starting with Roblox defaults. Streaming reduces the client working set; it does not turn replicated non-Workspace storage into spatially streamed storage.
- Keep detailed world content in modular spatially bounded models. Use atomic streaming only when a complete logical assembly is required; avoid enormous atomic/persistent models that undermine streaming and memory constraints. Reserve persistence for truly necessary gameplay objects; use supported model LOD for distant visuals when appropriate.
- Client code MUST handle absent, partially available, streamed-out and returning instances. Resolve world references from stable IDs and lifecycle events; do not indefinitely wait for distant content or assume every server object is present. Render safe placeholders or gracefully disable only the affected interaction until relevant content arrives.
- Never place the full world, all cosmetic assets or all player-private inventories in ReplicatedStorage merely to avoid streaming. Keep server-only templates in ServerStorage and replicate/spawn only content that needs to be visible. Bound client-created visual effects; streaming may not automatically reclaim locally created objects.
- Test stream-in/out transitions, rapid movement and return to crowded farm areas. The authoritative state remains valid regardless of visibility.

## 7. Asset optimization and build-time batching

### 7.1 Purpose and limitations

The release build MUST have an explicit offline asset-optimization and validation stage covering static content before that content is published. Lune is the selected tool for orchestrating deterministic Roblox place/model transformations and validation. Pin its version in Rokit when introducing the stage. Production gameplay remains TypeScript; standalone Luau scripts under `tools/build/` are permitted for Lune tooling.

There are different optimizations with different consequences:

| Technique | What changes | Policy |
|---|---|---|
| Shared asset IDs / engine instancing | Reuses identical mesh/texture/material configurations so compatible instances can batch in the renderer. | First choice for repeating crops, fences, decorations and other repeated geometry; retain independent gameplay identities. |
| Model grouping or spatial chunking | Changes instance hierarchy/streaming organization. | Useful for organization, streaming and culling; grouping child MeshParts under one Model alone does **not** merge geometry or guarantee fewer draw calls. |
| True offline geometry batching | Combines eligible static meshes into pre-baked geometry, usually one MeshPart per compatible material/atlas/render bucket per bounded spatial chunk. | Opt-in, only when measured to improve target performance without weakening streaming/culling, collision, appearance or interaction. |

Lune's Roblox library deserializes and serializes `.rbxl` / `.rbxm` files and supports offline manipulation of instances. It is not the Roblox rendering/physics engine or a generic mesh/CSG baking service. Do not claim that reparenting, renaming or serializing instances performs geometric merging. Actual mesh baking requires a supported geometry tool (e.g. a reproducible offline mesh-authoring/baking step) and approved Roblox mesh assets or pre-authored Roblox model files. Lune then validates/selects/substitutes those assets into the built place; it must not pretend to turn arbitrary MeshIds into new mesh geometry or assume it can create or upload Roblox assets. Keep asset publishing authorized and separate from ordinary CI.

A batching pass can worsen performance if it produces large unique meshes, destroys engine instancing, combines distant objects, increases triangle count or overdraw, or makes more geometry visible/streamed at once. The premise is **reduce measured rendering cost**, not reduce the number of Models in Explorer. Do not batch all scenery indiscriminately.

### 7.2 Eligibility and preservation rules

- Use an explicit opt-in manifest/tag (e.g. `BatchableStatic`) plus a deterministic asset catalog. Identify source assets and stable batch/chunk IDs. Derive candidates from declared class/metadata, not guessed names alone.
- Only combine static, compatible visual-only geometry in the same bounded spatial/streaming and LOD region. Match materials, textures/UVs, transparency/render settings, shadow behavior and intended visibility; prefer canonical reusable meshes when they already instance efficiently. Keep geometry partitions small enough to benefit from culling and streaming.
- A batch candidate MUST NOT contain authoritative state, individual crops/harvest targets, movement, animations, scripts/remotes, prompts, touch listeners, joints/constraints with external dependencies, independently selectable objects, dynamic lights/effects, or references/tags that would lose meaning on replacement unless there is an explicitly tested preservation design. Default to rejecting ambiguous candidates.
- Preserve world transforms, appearance, object/plot identity exposed to gameplay, relevant attributes/tags, expected parent/streaming semantics and collision/query behavior. If baked visuals differ from collision geometry, preserve or create simple, separately validated proxies with the correct IDs and semantics.
- Store versioned source-to-batch mapping and approved baked assets/IDs. Prefer embedding a pre-authored replacement model with valid asset references, not guessing or rewriting mesh IDs. Validate all required content is available to the experience and maintain a rollback path.
- Every transform must be deterministic and independently testable; detect an already optimized input or make reapplication idempotent so the same geometry is not substituted twice. Sort traversal/manifests where output depends on order. Never overwrite source assets or the unoptimized input. Unexpected instances, incompatible candidates or serialization errors should fail validation or be explicitly reported as skipped according to policy, not silently delete or mutate them.
- A batch is only promoted when a representative benchmark shows a useful improvement (draw calls/frame time and any relevant memory or streaming cost) without regression in gameplay, visual fidelity, interaction, load time or collision. Instance count and file size reductions are useful diagnostics but are not direct proof of rendering or runtime memory improvement.

### 7.3 Required build pipeline

The existing npm build compiles TypeScript and invokes Rojo. Introduce the following pipeline as a dedicated task **before the first gameplay/world-content release**; permit a reported, auditable no-op when the content contains no eligible candidates. The existing Lune tests and fixture builder do not implement the optimization stage.

```text
Versioned sources + Wally deps + asset catalog + prebaked replacements
                     |
             roblox-ts compilation
                     |
           Rojo -> raw place/model file
                     |
       Lune deserialize -> inspect/validate source
                     |
       canonicalization / eligible static substitutions
               / manifest-based chunking
                     |
       validate invariants -> serialize to distinct final file
                     |
    reopen final file + compare report + runtime/device acceptance
                     |
        publish only the validated final .rbxl (or .rbxm)
```

Implementation contract:

1. Pin Lune in `rokit.toml`; store reusable offline scripts/tests in `tools/build/`. Use a supported Lune Roblox API to read the Rojo output, validate the expected DataModel/model roots, and serialize a separate optimized artifact.
2. Keep an unoptimized intermediate under ignored `dist/` (e.g. `dist/raw/grow-a-farm.rbxl`). Write the validated result to `dist/grow-a-farm.rbxl`, preserving the existing release contract. Use distinct files and fail if validation or serialization fails. For a standalone model, use Lune's model read/write API instead of place serialization.
3. Use a deterministic versioned manifest of candidate IDs, canonical asset references, pre-baked replacements, and preservation expectations. The optimization stage MUST support audit/dry-run mode and an explicit no-op result when no eligible content exists. Do not fabricate mesh statistics that the offline library cannot obtain.
4. Emit a concise machine-readable optimization report with source/build revision, tool versions, candidate/accepted/skipped/rejected counts and reasons, before/after instance counts and unique asset IDs as obtainable, replaced asset/chunk mapping, output file size, validation outcomes, and geometry metrics only when the source catalog provides verified data. Preserve report artifacts in CI and relevant measured evidence under the task's `.dev/<slug>/artifacts/`.
5. Validate structural and gameplay invariants, expected critical instances and scripts, transforms, asset references, tags, collision/proxy metadata, serialization round-trip and ability to load the final place in Studio. Include a fixture with both an eligible batch and protected ineligible instances. Test determinism by rebuilding the same input; compare normalized content/report when binary encoding differences aren't meaningful.
6. Wire the stage into `npm run build`, build CI and release CI so downloadable releases use the validated output and the same pinned tools. Upload the report as a CI artifact. Never silently fall back to publishing raw output if an enabled required pass fails. `rojo serve` may synchronize unoptimized authoring assets during iteration; optimized and unoptimized places must remain gameplay-equivalent. Use the optimized artifact for performance acceptance.
7. Actual visual/physics correctness, culling, render cost and device performance MUST be tested inside Roblox/Studio and on baseline hardware. Lune cannot supply render timings and is not a substitute for engine execution.

## 8. Profiling, testing and release verification

### 8.1 Required test method for runtime and content changes

Test the relevant subset of the following matrix for each runtime/content task, and cover the complete matrix before declaring a release mobile-ready. Create representative worst cases from the intended game rules, not an empty map. Record player/entity cardinality, graphics level, viewport, input method, network, scenario, hardware, revision, duration, and before/after metrics.

| Scenario | Required coverage |
|---|---|
| Cold join, warm join, reconnect | Time to useful interaction, successful snapshot, incremental loading, failure/recovery states. |
| Normal and maximum intended farm/plot density | Client frame p50/p95/p99, render/draw-call/triangle diagnostics, memory peaks, server processing and network activity, steady-state density. |
| Crowded area and view changes | Worst-case camera direction, transparent scenery/effects and culling; low/high graphics quality. |
| Multiple players repeatedly planting/harvesting/using UI | Data ownership, concurrent and duplicate commands, correctness, rate limits, replication bandwidth and server load. |
| Streamed areas / rapid travel | Missing/returning models, logical interactions, client memory, time to relevant content. |
| Long session / repeated navigation | Sustained performance after warm-up, leaks, connections and instance growth, GC and stutters; repeat opening/closing large lists. |
| Mobile phone, larger phone, tablet | Small/wide landscape and 4:3 tablet layouts, notches, reserved touch zones, thumb reach, long text, input switching, readable contrast, touch keyboard, rotated layout. |
| Slow/lossy network, save/load failures | Bounded queues/retries, pending/rejected commands, snapshot recovery, idempotency, safe persistence. |

Use Studio device emulation, real-device testing, Studio multi-client/server simulation and supported network simulation. Real phones/tablets are mandatory for release performance sign-off. Emulation covers layout, not budget-phone hardware capacity.

Use appropriate engine tools:

- MicroProfiler for frame-time spikes, engine thread work and labeled hot scopes (e.g. `debug.profilebegin` / `debug.profileend` used in measured scopes).
- Script Profiler for costly code; Developer Console / Performance Stats for client/server memory and network information; Scene Analysis for instance/asset/script-memory composition.
- Render Stats for draw calls and triangles. File size or Explorer counts are not GPU measurements.
- Creator Hub performance analytics after publication to track real-client behavior by device class and spot regressions, including memory-related exits and load-time trends where available.
- Record measurements before and after changes, same scene/route/content count and comparable conditions. Change one variable when investigating. Use multiple runs and note variance; a single smooth screenshot or FPS number is not sufficient evidence.

### 8.2 Automated and manual quality gates

Both build and release workflows MUST run `npm test` before building and `npm run test:place` on the production place before uploading or publishing. Commit validation remains independent.

| Check | Evidence |
|---|---|
| `npm run check:architecture` | [dependency-cruiser](.dependency-cruiser.cjs) checks resolved imports, including type-only edges, cycles, runtime boundaries and private modules. [ESLint](eslint.config.mjs) flags engine globals in portable code, service locator imports and camera or replication access in views. |
| `npm run test:unit` | Lunit executes isolated roblox-ts output through Lune. Tests include field assignment, duplicate claims, regrowth, item conservation and mirror reconciliation. |
| `npm run test:place` | Lune opens the built place, checks entry points and framework mounts, and rejects test packages and fixtures. |
| [Studio suite](tests/README.md) | Engine behavior, remounts, assignment privacy, multi-client gameplay and frame samples. A simulated detach is distinct from a real memory-driven eviction. |

Static checks cannot establish transaction correctness, indirect engine access, ownership, resource cleanup or performance. Review these through the call paths and measurements in section 9. Keep reusable tests under `tests/`, outside production mappings. Store task-specific experiments, measurements and results under `.dev/<slug>/artifacts/` and summarize them in the task record. Reserve `tools/build/` for reusable offline asset processing in section 7.

- Compile with roblox-ts using strict project configuration. Keep Wally/npm lockfiles and Rokit versions pinned. Run build and relevant automated checks; generated place/model output is not manually edited or committed as source.
- Test domain rules (including edge cases, timestamps, bounds), validation/contracts (wrong types, malformed IDs, NaN, oversized payloads, spam), service flows (authorization, insufficient resources, duplicate/reordered requests), projection reconciliation (stale/missing deltas, reload), and persistence when present. Use a suitable test harness; offline Lune tests are useful for pure logic/build processing but cannot substitute for Studio integration tests.
- Add multi-client integration tests for changed client-server flows. Verify the server alone decides outcomes and private projection data does not leak. Test streaming and disconnect/reconnect behavior for affected world systems.
- For UI changes, verify small-phone/tablet layouts and actual touch behavior, accessibility, input switching, large data sets, latency states and relevant emulator/real-device evidence.
- For performance-sensitive changes, attach a benchmark when a baseline exists, with the comparison, scenario, expected worst-case scaling, and recommended alternative considered. Where real hardware is temporarily unavailable during development, record the exact missing test and risk, mark it pending, and do not describe the task or release as performance-verified.
- No release with failing required CI checks, unresolved architecture violations, failed required asset validation, material unaccepted performance regression, or missing baseline-device release sign-off. Record any explicitly accepted exception, owner, expiry/follow-up and impact. Acceptance of an exception cannot make an unmeasured metric verified.

## 9. Mandatory architecture-reviewer contract (Codex stop hook)

This section is an explicit checklist for the architecture reviewer invoked by the project's existing Codex stop hook (and for equivalent/manual reviews). The reviewer MUST read this file and `AGENTS.md` from the repository's current revision, read the active `.dev/<slug>/summary.md`, inspect the actual diff and relevant unchanged code/dependencies, and trace the affected call and data paths. Reviewing file names or a developer's prose summary alone is insufficient.

The task agent MUST identify the task slug and record verification evidence. The reviewer should independently verify claims using the actual implementation and available test/profiling evidence. If the hook cannot invoke, the task agent must report that the hook did not run; do not label an unexecuted review as passed.

### 9.1 Required checks for every review

| Rule | Review question |
|---|---|
| Dependency boundaries | Do transport/controllers call services/gateways? Are policy, code ownership, lifetime and infrastructure boundaries respected? |
| Authority and security | Can a modified client change canonical state, bypass ownership/rate limits, leak private data or repeat a transaction? Are all incoming values validated at runtime? |
| State/synchronization | Are snapshots/projections scoped, bounded and versioned as needed? Are pending, stale, out-of-order, streamed-out and reconnect states handled? |
| Data/lifecycle | Are persistence, concurrency, request budgets and failure states safe? Are all subscriptions/tasks/objects bounded and cleaned up? |
| Phone/tablet UX | Are touch, thumb zones, safe areas, responsive layout, accessibility, actual hit targets, latency states and input changes handled? |
| Performance/scaling | What is the worst-case cost in players, crops, UI rows, assets, events, network bytes, CPU/GPU/memory, and frequency? Does it introduce per-frame work, excessive replication, unbounded loops/queues, allocation or leaks? |
| Rendering and content | Is instancing/reuse possible? Are geometry density, LOD, transparency/shadows, physics, streaming and asset batching handled according to sections 6–7? |
| Validation/release | Is evidence appropriate to the risk? Are generated files reproducible, tests/builds green, and real-device claims actually supported? |

### 9.2 Performance review is required, not optional commentary

For **every runtime or content change**, the reviewer MUST explicitly analyze the performance impact, even if the code is functionally correct.

1. Identify hot paths, triggers/frequency, expected and maximum input size, asymptotic or bounded processing cost, allocation/lifecycle and relevant engine work. Distinguish client from server and CPU/physics/network from rendering/GPU/memory. Use measurements where available; do not invent precise timings.
2. **Suggest at least one viable alternative or optimization** for the affected design, such as event-driven rather than polling, timestamp-derived progression rather than per-entity ticks, bounded batching rather than one task/remote per item, incremental indices rather than global scans, instancing/reuse rather than unique geometry, or windowed UI rather than building off-screen rows. Compare correctness, complexity, memory, latency, streaming/culling and likely performance tradeoffs. If an alternative would be worse, say why current design is preferable instead of demanding premature optimization. For docs-only or other changes with no runtime effect, mark performance N/A and explain why.
3. Recommend the best option for the measured device target. Require a benchmark or concrete validation plan for an uncertain/material hotspot or significant asset/UI/network change. Do not approve a claim merely because it sounds plausible or improves an unrelated proxy metric.
4. Reference specific file paths, line numbers and the architecture section violated. Give actionable remedies for violations, ranked by risk; separate mandatory corrections from optional improvements. Re-review after corrections.

### 9.3 Review outcome

Return a short structured review:

- **Verdict:** `PASS`, `CHANGES_REQUIRED`, or `MEASUREMENT_REQUIRED`.
- **Blocking findings:** rule/section, file:line, observed issue, expected behavior, actionable fix.
- **Performance assessment:** hot paths/cardinality, potential bottleneck, evidence or unverified assumptions, alternative(s) and tradeoffs, recommendation.
- **Validation:** checks run, observed result, missing assertions/device scenarios.
- **Non-blocking suggestions:** practical improvements only.
- **Exceptions / follow-up:** explicit approved deviations, or none.

`CHANGES_REQUIRED` blocks completion for a clear MUST violation or correctness/security issue. `MEASUREMENT_REQUIRED` blocks performance acceptance when a material claim or release gate has no evidence. The task agent must remediate, rerun checks and obtain re-review before declaring completion; if blocked by unavailable hardware/tooling, report exactly what remains and do not claim the gate passed. A documentation-only task does not require runtime benchmarks.

A task agent or reviewer MUST NOT rewrite this architecture simply to approve a noncompliant implementation. Propose a separate, justified decision in the task record and obtain owner approval for material deviations or changes to acceptance criteria. Keep architecture rules current through deliberate reviewed changes.

## 10. Reference material

These primary sources informed the architecture. The concrete device budgets, module boundaries, mirror contract and review procedures above are project-specific engineering decisions, not platform guarantees.

### Roblox Creator Hub

- [Security and cheat mitigation tactics](https://create.roblox.com/docs/scripting/security/security-tactics)
- [Securing the client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- [Implement player data and purchasing systems](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing)
- [Cross-platform development](https://create.roblox.com/docs/projects/cross-platform)
- [Mobile input](https://create.roblox.com/docs/input/mobile)
- [Position and size UI objects](https://create.roblox.com/docs/ui/position-and-size)
- [ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets)
- [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility)
- [Design for performance](https://create.roblox.com/docs/performance-optimization/design)
- [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- [Identify performance issues](https://create.roblox.com/docs/performance-optimization/identify)
- [Monitor performance](https://create.roblox.com/docs/performance-optimization/monitor)
- [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- [Task scheduler](https://create.roblox.com/docs/performance-optimization/microprofiler/task-scheduler)
- [Scene Analysis](https://create.roblox.com/docs/performance-optimization/scene-analysis)
- [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- [Streaming techniques and conversion](https://create.roblox.com/docs/workspace/streaming/techniques)
- [Custom 3D assets](https://create.roblox.com/docs/art/modeling)
- [MeshPart](https://create.roblox.com/docs/reference/engine/classes/MeshPart)
- [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes)

### Architecture and toolchain

- [Ports and adapters, Alistair Cockburn](https://alistair.cockburn.us/hexagonal-architecture/) — isolating application logic for testing
- [Roblox laser tag sample](https://create.roblox.com/docs/tutorials/curriculums/gameplay-scripting/implement-blasters) — one mechanic with configuration-driven variants
- [Flamework installation](https://flamework.fireboltofdeath.dev/docs/installation/) and [component lifecycle](https://github.com/rbxts-flamework/components/blob/master/src/components.ts)
- [Lunit](https://github.com/brandondkong/lunit) and [dependency-cruiser rules](https://github.com/sverweij/dependency-cruiser/blob/main/doc/rules-reference.md)

- [roblox-ts documentation](https://roblox-ts.com/docs/)
- [Rojo documentation](https://rojo.space/docs/)
- [Rokit](https://github.com/rojo-rbx/rokit)
- [Wally](https://github.com/UpliftGames/wally)
- [Lune Roblox place/model API](https://lune-org.github.io/docs/api-reference/roblox/)
