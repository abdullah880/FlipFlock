# Flip Flock — Technical Design Document (TDD)

| Field | Value |
|---|---|
| Document | TDD.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue; DEC items marked **[PROPOSED]** await approval (§38) |
| Primary source | GDD v1.0, especially §12 (architecture), §3 (rules), §5 (solver), §13 (data), §14 (save/performance) |
| Related | [PRD.md](PRD.md) · [FSD.md](FSD.md) · [DATA_DICTIONARY.md](DATA_DICTIONARY.md) · [TEST_PLAN.md](TEST_PLAN.md) · [roadmap.md](roadmap.md) |

## 1. Document Control and Version

TDD v1.0, 2026-12-12. Authoritative technical companion to the GDD. Change control: any change to rules-bearing interfaces (§29) or threading contracts (§25) requires a DEC entry (§38.1) and regression of the full headless suite. GDD §3 rules override everything; where the GDD is silent, decisions in §38 are the record — none may be implemented as if final while marked `[PROPOSED]`.

## 2. Purpose and Technical Scope

Define how Flip Flock is engineered so that a solo developer and AI coding agents can implement it without architectural guesswork. Scope: the complete Godot project — logic core, gameplay presentation, UI screens, services (save, audio, haptics), solver/validator tooling, CI, Android/iOS export. Post-MVP systems (ads, IAP, analytics, hints) are specified only to the extent needed to keep their seams behind interfaces (§22.10, §12 of the GDD); their internals are out of scope.

## 3. Technical Assumptions and Constraints

1. Gameplay logic is instant; all animation is presentation over committed state (GDD §3.6, §8.2).
2. The logic core has **zero SceneTree dependencies** and runs headless under `godot --headless` (GDD §12.2).
3. R1–R10 live in exactly one module, `GridModel` (GDD front matter, §12.3); the solver and UI call it, never re-implement it.
4. MVP performs zero network calls (GDD §12.7); no ad/IAP SDK is linked into MVP builds.
5. Bird count ≤ 14 and grid ≤ 8×8 for all published content (GDD §3.10, §13.1) — solver tractability is part of the content contract.
6. Physics engine unused; all motion is tweened (GDD §12.2).
7. Portrait locked, 1080×1920 logical design resolution (GDD §1.1, §12.2).

## 4. Technology Stack

Godot 4.3+ with GDScript is the approved stack (GDD §12.1 recommendation; rationale: zero licensing risk, small exports, first-class 2D, headless pure-logic core, AI-agent-friendly text scenes). Comparison against Unity 2022 LTS and Flutter+Flame is recorded in GDD §12.1 and not re-litigated here. Tooling: GUT for unit tests (GDD §16.1), Godot import pipeline for atlas packing (GDD §7.7), `gdformat`/`gdlint` for style **[PROPOSED: DEC-009 includes CI lint choice]**.

## 5. Exact Godot Version and Compatibility Requirements

GDD specifies "Godot 4.3+" but does not pin a patch version. For reproducible builds (export templates, CI, agent parity):

- **DEC-001 [PROPOSED]**: Pin **Godot 4.3-stable** (exact stable release of the 4.3 line available at Phase 0; record the exact version + template hash in `project.godot` notes and CI config). Upgrades (e.g., 4.4) are explicit decisions with a full regression pass. Approval required before Phase 0.
- Compatibility floor: Android 8.0 (API 26+), iOS 14+ (GDD §1.1). Architectures: Android arm64-v8a + armeabi-v7a; iOS arm64. GDScript only — no C#/mono, keeping templates ~25–45 MB (GDD §12.1).

## 6. Runtime Configuration

| Setting | Value | Source |
|---|---|---|
| Viewport | 1080×1920 logical | GDD §12.2 |
| Stretch mode / aspect | `canvas_items` / `expand` | GDD §12.2 |
| VSync | on | GDD §12.2 |
| Frame rate | 60 target / 30 floor | GDD §1.1 |
| Orientation | Portrait locked; device rotation causes no relayout | GDD §1.1, §16.4 |
| Physics | Unused — no physics ticks in gameplay scenes | GDD §12.2 |
| Input | Touch tap + swipe; Android back button; iOS edge gesture → ScreenManager | GDD §12.2 |

All timing/color/economy constants live in `game_constants.gd` (GDD §12.4) — no magic numbers in modules.

## 7. High-Level Architecture

Three layers, strictly ordered (GDD §12.3):

1. **Core (pure logic)** — `src/core/`: GridModel, LevelData, LevelManager, Solver, SaveManager, constants. No scene references; unit-tested headless.
2. **Gameplay (presentation)** — `src/gameplay/`: GameController (FSM), BoardView, BirdView, RotationController, InputHandler, AnimationCoordinator. Renders state committed by the core.
3. **UI + Services** — `src/ui/` (screens, ScreenManager, widgets) and `src/services/` (AudioManager, Haptics; Post-MVP stubs behind interfaces: Ad/IAP/Analytics).

Presentation never mutates rules state. The solver consumes the same GridModel functions as the game (GDD §5.3).

## 8. Architecture Diagram (Mermaid)

Render with any Mermaid-capable viewer (IDE plugin, mermaid.live). Text diagram equivalent: GDD §12.3 Figure 7.

```mermaid
flowchart TB
    subgraph UI["UI layer (src/ui)"]
        SCR["screens/*.tscn"]
        WID["widgets"]
        SM["ScreenManager"]
    end
    subgraph GP["Gameplay layer (src/gameplay)"]
        GC["GameController (FSM, owns GridModel)"]
        BV["BoardView / BirdView"]
        RC["RotationController"]
        IH["InputHandler"]
        AC["AnimationCoordinator"]
    end
    subgraph CORE["Core layer (src/core, headless)"]
        GM["GridModel (R1-R10 ONLY)"]
        LD["LevelData"]
        LM["LevelManager"]
        SV["SolverService (static, thread-safe)"]
        SAV["SaveManager"]
        CONST["game_constants"]
    end
    subgraph SVC["Services (src/services)"]
        AUD["AudioManager"]
        HAP["Haptics"]
        PM["Ad/IAP/Analytics (Post-MVP, flags)"]
    end
    SM --> GC
    SCR --> SM
    IH --> GC
    GC --> GM
    GC --> AC
    AC --> RC
    AC --> BV
    BV --> GM
    GM --> SV
    GC --> LM
    LM --> LD
    GC --> SAV
    GC --> AUD
    GC --> HAP
    PM -.flagged off.-> GC
```

## 9. Layer Responsibilities

| Layer | May do | May NOT do |
|---|---|---|
| Core | Own rules, validation, state, snapshots, solver, persistence I/O | Reference nodes, scenes, display, input, audio buses |
| Gameplay | Translate committed state to visuals; sequence animations; lock input | Re-implement or bypass rules; mutate state except through GridModel API |
| UI/Services | Screens, navigation, audio playback, haptics, persistence triggers | Contain gameplay logic; call GridModel directly (GameController mediates) |

Cross-layer communication: signals upward, calls downward, plus `call_deferred` from workers (§25).

## 10. Project Directory Structure

Authoritative from GDD §12.4:

```text
res://
  project.godot
  main.tscn                          # root: ScreenManager + autoload services
  src/
    core/                            # pure logic; no scene refs; unit-tested
      grid_model.gd                  # R1-R10 + waves + snapshots
      level_data.gd                  # LevelData parse/validate
      level_manager.gd               # registry + unlocking
      solver.gd                      # CAN_SOLVE / ANALYZE (static)
      save_manager.gd                # atomic IO + migrations + recovery
      game_constants.gd              # timings, economy, colors, thresholds
    gameplay/
      game_controller.gd             # gameplay FSM; owns a GridModel [DEC-013]
      board_view.gd                  # renders grid from GridModel signals
      bird_view.gd                   # per-bird sprite/tween/badge
      rotation_controller.gd         # wave animation sequencing (visual only)
      input_handler.gd               # hit test, gestures, input lock
      animation_coordinator.gd       # escape -> wave -> settle
    ui/
      screens/                       # splash, menu, level_select, gameplay,
                                      # pause, settings, complete, deadlock,
                                      # daily, cosmetics, rewarded, premium
      widgets/                       # buttons, star_row, token_badge, coach_mark
      screen_manager.gd
    services/
      audio_manager.gd  haptics.gd
      ad_manager.gd     iap_manager.gd   analytics.gd   # Post-MVP (flags)
  assets/
    sprites/  ui/  fx/               # atlas-packed on import
    audio/  music/  sfx/
    fonts/
  data/
    levels/                          # w1.json ... w8.json (15 levels each)
    cosmetics.json  achievements.json  daily_pool.json
  tests/
    grid_model_test.gd  solver_test.gd  save_test.gd  run_all.gd
```

`game_controller.gd` is **[PROPOSED: DEC-013]** — it appears in the GDD §12.3 architecture diagram ("GameController — gameplay FSM, owns a GridModel") but was omitted from the module table and folder list; adding it as specified above reconciles the GDD's own diagram with its structure. Approval required at Phase 2.

## 11. Module Responsibilities

Condensed register; full interface contracts in §29.

| Module | Responsibility | Key signals / API | Threading |
|---|---|---|---|
| GridModel | ONLY home of R1–R10: state, validation, escape, waves, snapshots, deadlock detection | `bird_escaped`, `rotation_applied(changes)`, `move_failed(bird_id, blocked_at)`, `board_cleared`, `deadlock_reached` | Main thread only |
| GameController | Gameplay FSM; owns GridModel; orchestrates one resolution window end-to-end | consumes InputHandler events; drives AnimationCoordinator; emits UI-facing state | Main thread only |
| LevelManager | Registry of world files; strict schema + bounds validation; world/unlock metadata | `load_level(id)`, `is_unlocked(id)` | Main thread |
| LevelData | Immutable parsed level (grid, entities, tiles, obstacles, meta) | value object | Main thread |
| SolverService | `CAN_SOLVE`, `ANALYZE`, first-move options; budgeted, deterministic | static funcs; result via `call_deferred` | Worker thread; see §25 |
| InputHandler | Hit-testing; tap vs swipe disambiguation; input lock window | tap: <200 ms and <12 px; swipe: ≥24 px, dominant axis (GDD §12.3) | Main thread |
| AnimationCoordinator | Sequences escape → wave → settle; guarantees unlock; honors reduced motion | single `resolve(bird, wave)` coroutine | Main thread |
| RotationController | Wave ANIMATION sequencing only; zero logic | consumes `Array[{id, from, to}]` | Main thread |
| BoardView / BirdView | Render grid/birds from GridModel signals; tweens, badges, particles | view-only | Main thread |
| ScreenManager | Scene stack, 180 ms transitions, back-gesture routing | `push/pop/replace` | Main thread |
| SaveManager | Atomic saves, versioned migrations, recovery ladder | `save/load/reset_progress` | Main thread (writes are <10 ms, GDD §14.2) |
| AudioManager | Buses Master/Music/SFX; pooled playback; ducking | `play(sfx)`, `set_bus_level` | Main thread; streams preloaded at boot |
| Haptics | iOS impact / Android vibration wrappers | intensity presets | Main thread |
| Ad/IAP/Analytics | Post-MVP only; behind `AdProvider`/`StoreProvider`; feature flags | idempotent `grant(sku)` | n/a in MVP |

## 12. Module Dependency Rules

1. Dependencies point downward only: UI → Gameplay → Core. Core imports nothing from Gameplay/UI.
2. GridModel is imported by SolverService, GameController, and tests — and by nothing else that contains rule logic. Rule logic duplication anywhere is a defect (GDD §16.1 principle).
3. Views subscribe to GridModel signals; they never write to GridModel.
4. Services never import gameplay modules; they are leaf consumers of events.
5. No module may read `data/levels/*.json` except through LevelManager.
6. Post-MVP modules are compiled behind feature flags and MUST NOT appear in MVP import graphs (GDD §12.3 "PM builds exclude them").

```mermaid
flowchart LR
    SCR[screens] --> GC[GameController] --> GM[GridModel]
    IH[InputHandler] --> GC
    AC[AnimationCoordinator] --> RC[RotationController] --> BV[BoardView]
    GC --> AC
    BV --> GM
    SOL[SolverService] --> GM
    GC --> LM[LevelManager] --> LD[LevelData]
    GC --> SAV[SaveManager]
    GC --> AUD[AudioManager]
    GC --> HAP[Haptics]
```

## 13. Core Gameplay Architecture

One resolution window (GDD §3.6 ON_TAP, §8.2):

1. **Tap** → InputHandler hit-tests a living bird; if input unlocked, forwards to GameController.
2. **Validate** → `GridModel` checks path (R3, `IS_VALID_ESCAPE`, O(rows+cols), ≤7 cell checks on 8×8).
3. **Commit** — logic completes instantly and atomically: `snapshot pushed → bird removed → moves+1 → wave array built and applied → win/deadlock evaluated`. Only now do animations start.
4. **Present** — AnimationCoordinator plays escape (280 ms) then wave (250 ms) from the `wave` payload; ripple stagger is visual only.
5. **Settle** — at ≤550 ms total, input unlocks. Taps during the window are dropped, not queued (GDD §3.4).

The `wave` array `[{id, from, to}]` is the single data contract between logic and presentation (GDD §3.6): BoardView animates from it, RotationController sequences it, tests assert on it. Animation timing never feeds back into rules.

## 14. GridModel Architecture

- Pure `RefCounted` (GDD §12.5); no scene refs; constructible in headless CI.
- Internal state: rows, cols, birds (id, type, row, col, dir), tiles, obstacles, undo stack, move counter. Positions never change during play (GDD §5.1): a bird either stays on its cell or leaves the board — the state key exploits this.
- Direction math: CW rotation is `(dir + delta) mod 4`; double birds use delta 2 (GDD §3.1, §3.6).
- `IS_VALID_ESCAPE` scans from the cell after the bird; returns `CLEAR` or `BLOCKED_AT(r,c)` (drives shake direction and Tier-2 hint text, GDD §3.5).
- `APPLY_ESCAPE`: removes bird first (R5), then collects the wave in ascending id order (determinism) and applies it atomically (R6/R7). Locked birds skipped; compass birds skipped (no direction); double birds +2 applied exactly once (3.4 defensive policy: a bird is rotated at most once per wave).
- Snapshots: pushed before every successful escape; contain living set as `(id, type, row, col, dir)` tuples + move counter; tiles/obstacles excluded (immutable per level, GDD §3.9). `restore` is byte-exact.
- Deadlock: `is_deadlocked()` evaluated by GameController only after each escape resolves (R9) — never mid-animation.
- `state_key()` (GDD §5.2): canonical sorted `id:DIR_CHAR;` string; compass uses `X`; used by solver memoization, duplicate prevention, and test assertions.

## 15. LevelData and LevelManager Architecture

- `LevelData`: immutable parse of one level object (schema v2 — [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §10). Validation is strict: unknown fields are errors (GDD §13.1); bounds 2×2–8×8; entities 1–14; unique ids and cells; `dir` required for non-compass, MUST be absent for compass.
- `LevelManager`: loads world files `data/levels/w{n}.json`; `load_level(id)` returns LevelData after validation; `is_unlocked(id)` consults SaveManager progress (GDD §9.1: sequential only). Level JSON failure in shipped builds is impossible (bundled + CI-gated) but the gameplay screen still renders a full-screen Retry card rather than crashing (GDD §6.5).
- **DEC-002 [PROPOSED]**: world file root = a JSON **array of 15 level objects** (each object already carries `world` and `index`, GDD §13.1); no wrapper object. The GDD says only "w1.json contains 15 level objects" (§13.1). Approval required before Phase 4 content tooling.

## 16. GameController and Gameplay State Machine

GameController owns exactly one GridModel per level attempt and exposes the gameplay FSM:

```mermaid
stateDiagram-v2
    [*] --> LOADING
    LOADING --> PLAYING: level valid + board presented
    LOADING --> LOAD_FAILED: parse/validation error -> Retry card
    PLAYING --> RESOLVING: valid escape committed
    PLAYING --> PLAYING: blocked tap (feedback only)
    RESOLVING --> PLAYING: settled (<=550 ms) + no end condition
    RESOLVING --> WON: living count 0 (R8)
    RESOLVING --> DEADLOCKED: R9 true
    PLAYING --> PAUSED: focus loss / pause button
    RESOLVING --> PAUSED: focus loss during window -> finish window on resume
    PAUSED --> PLAYING: resume
    PLAYING --> EXIT: quit to map (undo stack cleared)
    WON --> [*]
    DEADLOCKED --> PLAYING: undo (pop snapshot) / restart
```

Rules: undo/restart are available in PLAYING and DEADLOCKED; restart during RESOLVING is input-locked (GDD §16.4); app suspension pauses tweens and completes the window from committed state on resume (logic is already final, so resync is trivial — [FSD.md](FSD.md) §26).

## 17. BoardView and BirdView Responsibilities

- BoardView: builds cells from LevelData; scales so `cellSize = min(availWidth/cols, availHeight/rows)`, never below 44 dp (GDD §6.5); dims 8% during resolution; plays confetti/flock on win.
- BirdView: one node per living bird (≤14 — pooling unnecessary at this scale, but nodes MUST be freed on escape and on scene exit); idle bounce with per-bird phase; renders direction via beak/eye/wing geometry (GDD §7.3–7.4); badges for specials (Post-MVP content); consumes `rotation_applied` to tween rotation (250 ms ease-out-back, 5° overshoot); plays blocked shake away from the `BLOCKED_AT` cell (150 ms, ±6 px, 3 oscillations).
- Views read state only via GridModel signals and payloads; no view writes to the model.

## 18. RotationController and Animation Coordination

- RotationController sequences the wave payload with the ripple stagger (40 ms × Chebyshev distance from the escape cell — GDD §7.6) and contains zero logic (GDD §12.3).
- **CR-002 / DEC-006 [PROPOSED]**: an 8×8 board allows Chebyshev distance 7 → last bird's rotation would finish at 280 + 280 + 250 = 810 ms, violating the ≤550 ms window (GDD §8.2 "MUST NOT exceed 550 ms"). Proposed fix: per-bird stagger = `min(40 ms × Chebyshev, 60 ms)` and each spin duration 190 ms so the whole wave completes within the 250 ms wave budget; total remains 280+250+20 = 550 ms. Logic timing unaffected. Approval required before Phase 5 animation implementation; until approved, implement the cap as the default and flag the constant `RIPPLE_STAGGER_CAP_MS` in `game_constants.gd`.
- Reduced Motion (GDD §8.2, §15.3): halve durations, remove shake/particles/stagger/overshoot; logic timing identical; input unlock timing follows the reduced-motion budget.

## 19. InputHandler Architecture

- Hit-test: board-local touch → cell → living bird id (tap targets ≥48 dp; cells ≥44 dp — GDD §15.1).
- Gesture disambiguation (GDD §12.3): tap = release <200 ms and <12 px movement; swipe = ≥24 px with a dominant axis (used by compass dial Post-MVP; MVP uses tap only).
- Input lock: `locked` flag during the resolution window; taps while locked are **dropped, not queued** (GDD §3.4); multi-touch: only the first contact in a window is processed (GDD §3.4).
- Emits `bird_tapped(bird_id)` to GameController; never calls GridModel directly.

## 20. ScreenManager Architecture

Stack-based navigation (GDD §6.0): `push/pop/replace`; Android back and iOS edge-swipe pop one level; every screen ≤3 taps from any other; transitions 180 ms fade + 12 px slide; screens lazy-loaded and freed on pop (GDD §14.4). MVP screen set: Splash (6.1), Loading (6.2), Main Menu (6.3), Level Select (6.4), Gameplay (6.5), Pause overlay (6.6), Settings (6.7), Level Complete overlay (6.8), Deadlock overlay (6.9). Post-MVP screens exist as stubs behind flags only.

## 21. SaveManager Architecture

- Storage: `user://save.json`, schema v3 ([DATA_DICTIONARY.md](DATA_DICTIONARY.md) §19), <20 KB (GDD §14.2).
- Writes: serialize → `save.tmp` → flush → atomic rename to `save.json`; previous good copy retained as `save.bak` before overwrite (GDD §14.2).
- Loads: forward-only migration chain by `schemaVersion` (§14.2); higher-than-build versions: preserve known fields, default unknown, warn (forward compatibility).
- Recovery ladder: parse save → parse bak → defaults + (Post-MVP) purchase restore; corrupt file preserved as `save.corrupt`; player-facing toast tells the truth (GDD §6.0, §14.2).
- Autosave triggers: level complete, settings change, inventory change, app pause (GDD §14.2). In-progress boards are never persisted (GDD §14.1).
- **DEC-005 [PROPOSED]** (CR-005): GDD T21 references "Migration v1→v3" and §14.2 defines a v1→v2→… chain, but no v1/v2 structures are specified anywhere. Since no build has ever shipped, no real v1/v2 saves can exist: v3 is the baseline; the migrator framework is implemented and tested against **synthetic fixtures** defined in [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §21; encountering a real v1/v2 file falls through to the recovery ladder. Approval required before Phase 6.

## 22. SolverService Architecture

- Static module (GDD §12.5); reuses `IS_VALID_ESCAPE`/`APPLY_ESCAPE` from GridModel — the same rules module as the game (GDD §5.3, §10.2).
- `CAN_SOLVE(state, failed, budget)`: memoized DFS over canonical state keys; depth bounded by N (every move removes a bird) so **any found solution is optimal-length**; deterministic child order (ascending bird id, compass dirs U,R,D,L); `failed` set makes re-exploration impossible (Markov property, GDD §5.4).
- `ANALYZE(level)`: solvable, firstMoveBranching, forcedDepth (greedy single-option walk), uniqueOrder (memoized solution counting, only for flagged levels) (GDD §5.3).
- Budgets (GDD §5.4): 2000 ms in-game Tier-3 (Post-MVP), 10 s validation, 60 s nightly. Timeout is a distinct outcome, never conflated with unsolvable.
- **DEC-003 [PROPOSED]** (CR-003): GDD §12.5's `can_solve(...) -> Array` cannot unambiguously represent timeout vs unsolvable vs invalid input (it overloads `null` and a `TIMEOUT` sentinel). Add a structured wrapper used by validator/CI/hints:

```gdscript
class_name SolveResult
enum Status { SOLVED, UNSOLVABLE, TIMEOUT, INVALID_INPUT, INTERNAL_ERROR }
var status: Status
var path: Array            # valid iff status == SOLVED
var visited_states: int
var elapsed_ms: int
var budget_ms: int
```

  MVP implements both: `can_solve()` (GDD contract, sentinel-based, used by tests T17–T19) and `solve_ex() -> SolveResult` (used by validator and future hints). Approval required before Phase 3.
- Termination proof (GDD §5.4): depth ≤ N ≤ 14; no cycles (bird count strictly decreases); each state enters `failed` at most once. Theoretical state space ≤ 4^14, but real branching collapses (thousands–low millions visited on published levels); `failed` memory ≤ ~100 MB offline at 1 M states.

## 23. Level Validation Architecture

Pipeline (GDD §5.5): author → strict schema check → rules sanity (bounds/occupancy) → `SOLVE` (10 s) → `ANALYZE` metrics → gates (GDD §4.5: 7 criteria incl. no initial deadlock, DS in band ±10, teaching branching ≥2, 14-bird/8×8 caps) → publish/hold. The `validation` block in level JSON is **tool-written only; hand edits are rejected by the validator** (GDD §13.1). Runs on every PR touching `src/core` or `data/levels`, plus nightly with 60 s budgets (GDD §16.3). CLI entry: `godot --headless --script tests/run_all.gd`, exit non-zero on any failure. This gate is the strongest QA guarantee in the project: an accidentally impossible level cannot ship.

## 24. Audio and Haptics Architecture

- AudioManager: buses Master/Music/SFX; all streams preloaded at boot; pooled playback, zero per-frame allocations (GDD §8.5, §14.4). SFX mono OGG 44.1 kHz, −12 LUFS on the SFX bus; 10 named SFX per GDD §8.3. Music: menu loop (84 BPM), gameplay loop (92 BPM) with a melody layer ducked −6 dB during resolution windows via bus side-chain, not code (GDD §8.4). Win sting replaces the loop on Level Complete.
- Haptics: iOS `UIImpactFeedbackGenerator` (light on escape, medium on blocked, pattern on stars); Android 10 ms vibration, amplitude 40 for blocked (GDD §3.8); single master toggle persisted in settings.
- Every audio cue has a visual twin; the game is fully playable muted (GDD §8.3).

## 25. Main-Thread and Worker-Thread Boundaries

Normative threading model:

| Concern | Rule |
|---|---|
| Main thread | ALL GridModel mutation, gameplay FSM, views, save I/O, audio, haptics |
| Worker thread | Only solver DFS (`CAN_SOLVE`/`ANALYZE`) — Tier-3 hints (Post-MVP) and CI validation runs |
| Data crossing boundary | Input: an immutable `Dictionary` snapshot of state (deep-cloned by `GridModel.export_snapshot()`); Output: `SolveResult` value object |
| Shared mutable state | None. The worker NEVER touches the active GridModel or SceneTree (master prompt §5.8) |
| Result delivery | Worker completes → `call_deferred` back to main thread only |
| Stale results | **DEC-012 [PROPOSED]**: each request carries a monotonically increasing `request_id`; GameController discards results whose id ≠ the current generation (covers level change, restart, undo during compute — GDD §10.2 "state changes cancel the request") |
| Cancellation | Cooperative: atomic cancel flag checked at every node expansion; canceller never blocks |
| Budget expiry | Checked at node expansion; yields TIMEOUT (never UNSOLVABLE) |
| Level change during compute | Request invalidated (request_id mismatch); thread finishes or is cancelled; result discarded; caller refunds (Post-MVP hints) |
| Thread lifecycle | One worker `Thread` per request (Post-MVP) or per CLI batch; `wait_to_finish()` before freeing; no thread pools needed at MVP scale |
| CI/offline validation | Runs headless on the process main thread via CLI script (no UI to block) |

## 26. Data Flow Diagrams

Escape + rotation wave (logic instant; animation follows):

```mermaid
sequenceDiagram
    participant IH as InputHandler
    participant GC as GameController
    participant GM as GridModel
    participant AC as AnimationCoordinator
    participant BV as BoardView
    IH->>GC: bird_tapped(id) [input unlocked]
    GC->>GM: try_escape(id)
    GM-->>GC: CLEAR -> snapshot push, remove, moves+1, wave applied
    GM-->>AC: rotation_applied(wave) + bird_escaped(id)
    GM-->>BV: state changed signals
    AC->>BV: escape anim 280ms, wave anim 250ms, settle 20ms
    GC->>GM: win? then deadlock?
    GC-->>IH: unlock input at <=550ms
```

Solver worker lifecycle:

```mermaid
flowchart LR
    REQ[request: snapshot + budget + request_id] --> CLONE[GridModel.export_snapshot -> immutable Dictionary]
    CLONE --> WK[Worker Thread: CAN_SOLVE on snapshot]
    WK -->|budget expired| TO[Status.TIMEOUT]
    WK -->|exhausted search| UN[Status.UNSOLVABLE]
    WK -->|path found| OK[Status.SOLVED + path]
    OK & TO & UN --> DEF[call_deferred to main]
    DEF --> STALE{request_id current?}
    STALE -- no --> DROP[discard result, refund if hint]
    STALE -- yes --> APPLY[deliver to caller]
```

Save/load lifecycle:

```mermaid
flowchart TB
    TRIG[autosave trigger: complete/settings/inventory/pause] --> SER[serialize v3] --> TMP[write save.tmp + flush] --> REN[atomic rename to save.json; old kept as save.bak]
    LOAD[app launch] --> PARSE{parse save.json} -- fail --> BAK{parse save.bak} -- fail --> DEF[defaults + recovery toast + keep save.corrupt]
    PARSE -- ok --> MIG{schemaVersion < build?} -- yes --> MIGRATE[run forward migrators] --> USE[load SaveData]
    MIG -- no/future --> USE
```

Screen navigation:

```mermaid
flowchart LR
    SPLASH -->|1200ms| MENU
    MENU -->|Play/Continue| LSEL[Level Select]
    LSEL --> GAME[Gameplay]
    GAME -->|pause| PAUSE[Pause overlay]
    GAME -->|win| DONE[Level Complete overlay]
    GAME -->|deadlock| DL[Deadlock overlay]
    DONE -->|Next| GAME
    DONE -->|Map| LSEL
    DL -->|Undo/Restart| GAME
    PAUSE -->|Resume| GAME
    PAUSE -->|Settings| SET[Settings]
    MENU --> SET
    SET --> MENU
```

## 27. Game State Lifecycle

Per-attempt lifecycle: level load → initial state (undo stack empty, moves 0) → tap/resolve cycles (snapshot before each successful escape) → WON (progress + stars recorded, autosave) or EXIT (stack cleared, nothing persisted — GDD §14.1) or DEADLOCKED → undo (pop, byte-exact restore) or restart (initial state, stack cleared) → repeat. Application lifecycle: pause → autosave + Pause overlay (GDD §6.6 auto-open on focus loss); resume → tweens resume; if the OS killed the process mid-window, the committed logic state was already final and the view resyncs from GridModel on next launch's fresh level load (in-progress boards are not persisted by design).

## 28. Signal and Event Contracts

GridModel (GDD §12.5, normative):

```text
bird_escaped(bird_id: int)                  # after removal commit
rotation_applied(changes: Array)            # [{id:int, from:int, to:int}] — presentation contract
move_failed(bird_id: int, blocked_at: Vector2i)
board_cleared()                             # R8
deadlock_reached()                          # R9
```

GameController → UI: `state_changed(state)`, `level_loaded(LevelData)`, `hud_updated(moves, living, total)`. InputHandler → GameController: `bird_tapped(id)`. BoardView → internal: `settle_finished()` consumed by AnimationCoordinator. SaveManager: `save_completed(ok)`, `recovery_event(kind)` (drives 6.0 toast). All signal payloads are value types; no Node references cross modules.

## 29. Function Signatures and Interfaces

Core module contracts (GDD §12.5; threading per §25). Final implementations MUST match these signatures unless a DEC changes them.

```gdscript
# grid_model.gd - the only place rules R1-R10 exist
class_name GridModel extends RefCounted

signal bird_escaped(bird_id: int)
signal rotation_applied(changes: Array)   # [{id: int, from: int, to: int}]
signal move_failed(bird_id: int, blocked_at: Vector2i)
signal board_cleared()
signal deadlock_reached()

func try_escape(bird_id: int) -> bool                       # false when blocked (R4 inert)
func try_compass_escape(bird_id: int, dir: int) -> bool      # Post-MVP entity; MVP-safe stub
func has_valid_escape(bird_id: int) -> bool
func valid_compass_dirs(bird_id: int) -> Array
func is_deadlocked() -> bool
func snapshot() -> Dictionary            # byte-restorable board state (3.9 contract)
func restore(snap: Dictionary) -> void
func export_snapshot() -> Dictionary      # immutable deep clone for solver worker [DEC-012]
func moves() -> int
func living_count() -> int
func state_key() -> String               # canonical key (GDD 5.2), used by tests
```

```gdscript
# solver.gd - static; MUST call GridModel functions, never re-implement rules
class_name Solver
static func can_solve(initial: Dictionary, budget_ms: int) -> Array   # [] | path | null | [TIMEOUT] (GDD contract)
static func solve_ex(initial: Dictionary, budget_ms: int) -> SolveResult  # DEC-003 structured contract
static func analyze(level: LevelData) -> Dictionary                   # metrics (GDD 5.3)
static func first_move_options(state: Dictionary, budget_ms: int) -> Array  # Tier-3 (Post-MVP)
```

```gdscript
# level_manager.gd / save_manager.gd
func load_level(id: String) -> LevelData      # strict validation; errors as return codes, not crashes
func is_unlocked(id: String) -> bool
func save(data: SaveData) -> void             # temp file + atomic rename + .bak
func load() -> SaveData                       # migrations + recovery ladder
func reset_progress(keep_purchases: bool) -> void
```

```gdscript
# game_controller.gd [DEC-013]
class_name GameController extends Node
enum State { LOADING, PLAYING, RESOLVING, WON, DEADLOCKED, PAUSED, EXIT }
func start_level(level_id: String) -> void
func on_bird_tapped(bird_id: int) -> void
func undo() -> bool
func restart() -> void
```

Input validation: all public functions reject out-of-range ids/directions with `push_error` + failure return; serialized data is validated per [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §22. Error behavior: core functions return typed failures (never abort gameplay); services degrade via the 6.0 toast+card pattern.

## 30. Error Handling

| Failure | Behavior | Source |
|---|---|---|
| Level JSON invalid at runtime | Impossible in shipped builds (bundled + gated); gameplay screen renders full-screen Retry card, no crash | GDD §6.5 |
| Save corrupt / unparsable | Recovery ladder; honest toast; `save.corrupt` retained | GDD §14.2 |
| Save write failure | Retry on next autosave trigger; no data loss window beyond session | GDD §14.2 |
| Solver timeout | Distinct TIMEOUT status; level held for redesign; never published | GDD §5.4 |
| Solver invalid input | INVALID_INPUT status; caller bug — asserts in dev builds | DEC-003 |
| Worker crash/exception | INTERNAL_ERROR result; main thread never blocks | §25 |
| Audio stream missing | Skip cue + log; game remains playable muted (visual twins) | GDD §8.3 |
| Device focus loss | Autosave + Pause overlay; resolution window completes on resume | GDD §6.6, §14.2 |

Policy: core code never trusts serialized input (strict validation); presentation code never assumes signal order beyond the documented contracts; all unexpected states fail loudly in dev (`push_error`) and gracefully in release (degrade + log).

## 31. Performance Constraints

Authoritative targets: GDD §14.3 (reproduced in [PRD.md](PRD.md) §16). Enforced constraints: frame budget rule — logic + view together <8 ms at 60 fps on the low-end device (GDD §14.4), verified by profiler gate T22; level load <100 ms / logic op ≤0.5 ms; undo <16 ms (GDD §3.9); resolution window ≤550 ms on-device (GDD §8.2); solver budgets 2 s / 10 s / 60 s (GDD §5.4). No claim may cite a theoretical bound as a performance guarantee (reachable-state analysis in GDD §5.4 is an estimator, not a promise).

## 32. Memory Management

Single 2048×2048 texture atlas (GDD §7.7, §14.4); FX from a preallocated pool of 128 particles; zero per-frame allocations in GridModel (snapshot arrays reused); tween-only animation; audio preloaded at boot; screens lazy-loaded and freed on pop; bird nodes freed on escape/exit (≤14 birds make pooling unnecessary); solver `failed` set lives per-solve and is discarded after (GDD §12.6); save files <20 KB. Targets: ≤180 MB low-end / ≤300 MB modern (GDD §14.3), verified by T32.

## 33. Save and Persistence Integration

SaveManager is a service owned by the application root, not by gameplay. GameController triggers saves on: level complete (progress + stars), settings changes (immediate apply + autosave), inventory changes (Post-MVP), app pause (GDD §14.2). Progress data consumed by LevelManager (`is_unlocked`) and Level Select (cleared/stars). In-progress boards are never saved; a quit mid-level is a designed restart (GDD §14.1). Reset Progress (Settings) wipes progress/stats but must keep purchase entitlements Post-MVP (`keep_purchases`).

## 34. Android and iOS Build Architecture

- Export presets: Android AAB (Play requirement; GDD §19.8), arm64-v8a + armeabi-v7a; iOS arm64 via Xcode project archive. Templates pinned to the exact Godot version (§5).
- MVP permission posture: no INTERNET permission on Android is the goal; if the export template requires it, stripping it is a Phase 9 verification item (GDD §12.7 "zero network calls"). iOS: no special entitlements.
- Orientation locked portrait via export settings; safe areas **[PROPOSED DEC-010]**: reserve `DisplayServer.get_display_safe_area()` margins for HUD placement (notch devices) — verify on iPhone 12/15 and a notched Android (GDD §16.5 matrix).
- Store plumbing (v1.2, Post-MVP): AdMob community plugin + Godot billing plugins behind `AdProvider`/`StoreProvider` wrappers (GDD §12.7); re-evaluate plugin support at build time.

## 35. CI and Automated Test Integration

- Runner: GitHub Actions **[PROPOSED: DEC-009]** — GDD specifies the gate (`godot --headless --script tests/run_all.gd`, exit non-zero on failure, run on PRs touching `src/core` or `data/levels` + nightly 60 s re-validation) but not the provider; any provider satisfying the same contract is acceptable.
- Jobs: (1) headless unit tests T01–T22; (2) level validation over the full catalog with `validation` block rewrite check; (3) gdlint/gdformat **[PROPOSED]**; (4) Android export dry-run on Linux; (5) iOS build validation requires a macOS runner — flagged as an external dependency (Apple Developer account) for Phase 9.
- Release builds cut only from green tags (GDD §16.3). Nightly job persists a regression report (per-level solver ms, visited states).

## 36. Logging and Debugging

- `Log` wrapper (levels DEBUG/INFO/WARN/ERROR); DEBUG compiled out of release except WARN+; file logging on desktop dev only.
- Diagnostics build extra: deadlock-at-move-0 offers Skip and logs the state key for the designer (GDD §6.9 edge note).
- Test hooks: `GridModel.state_key()` for assertions; solver path determinism (same input → identical path twice) is a testable property (T19).

## 37. Security and Privacy Constraints

MVP: no network permission, no accounts, no PII, saves local-only under `user://` (GDD §12.7). No secrets in the repository; store credentials live in CI secrets and Play/App Store consoles only. Post-MVP: analytics opt-in, batched, PII-free; IAP grants idempotent with receipt-based restore (GDD §12.7). Content rating E/4+; family-category compliance: no loot boxes, no gacha, no real-money randomness (GDD §11.5).

## 38. Architectural Decisions and Unresolved Questions

### 38.1 Decision register (DEC)

| ID | Decision | Status | Rationale | Approval |
|---|---|---|---|---|
| DEC-001 | Pin exact Godot 4.3-stable + matching export templates | PROPOSED | Reproducible builds/CI; GDD says "4.3+" only | Required (Phase 0) |
| DEC-002 | World file root = JSON array of 15 level objects | PROPOSED | GDD §13.1 says only "contains 15 level objects"; levels self-carry world/index | Required (Phase 4) |
| DEC-003 | Add `solve_ex() -> SolveResult` structured contract alongside GDD's `can_solve` | PROPOSED | Unambiguous SOLVED/UNSOLVABLE/TIMEOUT/INVALID_INPUT/INTERNAL_ERROR | Required (Phase 3) |
| DEC-004 | Clamp every DS input metric to [0,1] (incl. M) and define integer rounding (round-half-up) | PROPOSED | GDD §4.1 M = distinctMechanics/5 can exceed 1 with 6 tags → DS > 100; `meta.difficulty` is int with no rounding rule | Required (Phase 3) |
| DEC-005 | Save v3 is the migration baseline; migrators tested via synthetic fixtures; no real v1/v2 saves exist | PROPOSED | GDD §14.2/T21 reference v1→v3 but never define v1/v2 | Required (Phase 6) |
| DEC-006 | Cap ripple stagger (min(40ms×Chebyshev, 60ms), spin 190ms) to preserve ≤550ms window | PROPOSED | Resolves CR-002 arithmetic conflict (GDD §8.1 vs §8.2) | Required (Phase 5) |
| DEC-007 | Locked-bird content debuts v1.1 at L46 | PROPOSED | Resolves CR-001: GDD §18.2 clarification + §4.2 override its own table row | Required (v1.1 planning) |
| DEC-008 | Share-card export deferred to v1.1 | PROPOSED | Resolves CR-007: absent from §6.8 spec and §18.1 MVP list | Required (Phase 5/9 boundary) |
| DEC-009 | CI on GitHub Actions; gdlint/gdformat in CI | PROPOSED | GDD §16.3 defines the gate, not the provider | Required (Phase 0) |
| DEC-010 | Safe-area insets applied to HUD/board placement | PROPOSED | GDD lacks explicit notch guidance; device matrix includes notched devices | Required (Phase 5) |
| DEC-011 | iOS silent switch: music muted, SFX follow OS default behavior | PROPOSED | GDD is silent; OS-default is least surprising | Required (Phase 7) |
| DEC-012 | Solver request_id generation counter for stale-result rejection | PROPOSED | Implements GDD §10.2 "state changes discard the result" concretely | Required (Phase 3) |
| DEC-013 | Add `src/gameplay/game_controller.gd` (gameplay FSM owning GridModel) | **APPROVED 2026-12-14** | Resolves CR-013: GameController exists in GDD §12.3 diagram but not module table/folders | Approved via the designer's explicit Phase 2 start instruction (“Continue to Next Phase”, 2026-12-14), which unblocked this P2 prerequisite; recorded in DEVELOPMENT_LOG [P2] |

### 38.2 Conflict register (CR)

| ID | GDD reference | Problem | Impact | Proposed resolution | Approval required |
|---|---|---|---|---|---|
| CR-001 | §18.2 table vs its own clarification | Locked-bird debut: v1.2 (table) vs v1.1 (clarification + §4.2) | Release planning ambiguity for v1.1/v1.2 | DEC-007 (follow clarification) | Yes |
| CR-002 | §8.1 + §7.6 vs §8.2 | Ripple stagger (40ms × Chebyshev ≤ 7) can exceed the 550 ms resolution window | Input unlock timing violation on large boards | DEC-006 | Yes |
| CR-003 | §12.5 vs §5.3 | `can_solve -> Array` cannot distinguish timeout/unsolvable/invalid | Solver result ambiguity in validator and future hints | DEC-003 | Yes |
| CR-004 | §4.1 vs §13.1 | DS metric M unclamped (6 mechanic tags → DS > 100); rounding to int undefined | Difficulty gate 4 unreliable | DEC-004 | Yes |
| CR-005 | §14.2, T21 | Migration chain v1→v3 referenced; v1/v2 schemas never specified | Unimplementable migrators | DEC-005 | Yes |
| CR-006 | §13.1 | World JSON root structure unspecified | Parser cannot be written without a decision | DEC-002 | Yes |
| CR-007 | §9.8 vs §6.8, §18.1 | Share card implied MVP-adjacent but absent from MVP screen/feature lists | Scope creep risk | DEC-008 | Yes |
| CR-008 | §12.1 | "Godot 4.3+" — exact patch version unpinned | Non-reproducible builds/CI | DEC-001 | Yes |
| CR-009 | §6.x (none) | Safe areas/notches never specified | HUD clipped on notched devices | DEC-010 | Yes |
| CR-010 | §14.1 example | Sample save internally inconsistent (unlockedWorld 4 but w3_12 uncleared) | None — illustrative sample only | Editorial note; synthetic fixtures in tests | No (record) |
| CR-011 | §4.4 | Star rules change when hints launch (v1.1) | None — resolved inside GDD (MVP = 3 stars always, never reduced) | Record as resolved | No |
| CR-012 | §12.7 | MVP has no crash reporting/analytics | Beta stability measurement depends on store dashboards + manual logs | Record as accepted limitation | No |
| CR-013 | §12.3 diagram vs module table/folders | GameController missing from module table and folder structure | Gameplay FSM has no specified home | DEC-013 | Yes |
| CR-014 | §6.3 typo "Post-MPM" | Editorial: means Post-MVP | None | Editorial note | No (record) |
| CR-015 | DATA_DICTIONARY §2, §24.1 vs §10.1 | Level-id examples use zero-padded two-digit indexes ("w1_04", "w3_07") while the §10.1 schema pattern `^w[1-8]_(?:[1-9]\|1[0-5])$` forbids the leading zero | A strict parser would reject the GDD's own canonical example — the T01 fixture is "w1_04" (GDD §13.2) | Accept BOTH forms and normalize to int world/index (implemented Phase 1 in `LevelData.parse_level_id`; `LevelManager._sibling_id` emits the padded form) | Yes |
| CR-016 | TDD §16 FSM diagram vs §29 State enum | §16 shows a LOAD_FAILED state; the normative §29 enum has no such member | Retry-card wiring (GDD §6.5) had no specified code representation | Both normative contracts honored unmodified: a failed load HOLDS LOADING and surfaces `GameController.load_errors()` for the Phase 5 Retry card; no new state or signal invented (implemented Phase 2) | No (record; designer may request a LOAD_FAILED enum member) |
| CR-017 | DATA_DICTIONARY §24.4 vs §24.5 + R5/R6 | Example snapshot shows bird 1 dir=3 (L) “after step 2”; the §24.5 solution path + one wave rotation (+1, R6) derive dir=2 (D) after bird 2's escape | None — illustrative example only; T13 asserts the rules-derived value (noted in `tests/test_gameplay_state.gd` header) | Correct §24.4 to dir 2 (editorial, upon ratification); tests always derive from rules, never from examples | No (record) |

### 38.3 Unresolved-question policy

Every CR marked "Yes" blocks the affected roadmap phase until the designer approves its DEC. Agents MUST NOT implement a proposed resolution as if final (see [AGENTS.md](AGENTS.md) §18). Questions requiring designer input should be raised as new CR entries, never resolved silently.
