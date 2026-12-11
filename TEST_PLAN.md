# Flip Flock — Quality Assurance and Verification Plan (TEST_PLAN)

| Field | Value |
|---|---|
| Document | TEST_PLAN.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue |
| Primary source | GDD v1.0 §16 (testing), §4.5 (level gates), §14.3 (perf), §16.6 (release), T01–T22 |
| Related | [PRD.md](PRD.md) · [TDD.md](TDD.md) · [FSD.md](FSD.md) · [CHECKLIST.md](CHECKLIST.md) · [roadmap.md](roadmap.md) |

## 1. Testing Objectives

Prove, with evidence: (1) R1–R10 are implemented exactly once and identically across game, solver, validator, and tests; (2) 100% of published levels are solvable and meet all §4.5 gates — an accidentally impossible level cannot ship; (3) the ≤550 ms resolution window, performance targets, and accessibility requirements hold on the device matrix; (4) saves survive corruption, interruption, and version drift; (5) release gates are observable, not asserted.

## 2. Testing Scope

In: all MVP features (GDD §18.1), solver/validator tooling, save/migration machinery, UI screens 6.1–6.9, animations, audio, haptics, accessibility, Android/iOS builds. Out (verified only when scheduled): Post-MVP features (hints, ads, IAP, dailies, cosmetics, compass/special content) — their seams are smoke-tested behind flags but their behavior is not a v1.0 release criterion.

## 3. Test Strategy

Four layers (GDD §16.1): (1) headless unit tests on the logic core — GUT under `godot --headless`; (2) solver/validator CI over every level file — the strongest gate; (3) integration smoke tests on scene flows; (4) manual device matrix runs with recorded evidence. Principle: rules live in one module, so one suite proves the game, the solver, and (later) hints simultaneously.

## 4. Test Environment

- Dev/CI: Godot headless (version pinned per DEC-001) on Linux runners; `tests/run_all.gd` entry point; exit code non-zero on any failure (GDD §16.3).
- Devices: the GDD §16.5 matrix (§19 below); physical devices required for frame-rate/battery/haptic claims.
- Test data: canonical fixtures (GDD §3.7 boards, §13.2–13.5 examples), synthetic save fixtures (per DEC-005), seeded random boards for solver fuzzing.

## 5. Test Tools

GUT (Godot Unit Testing) for GDScript unit tests; Godot profiler + `--headless` scripted timing harness for T22; JSON Schema validation (level v2) via the validator; `gdformat`/`gdlint` style checks in CI **[PROPOSED: DEC-009]**; manual test log template (§25) for device evidence.

## 6. Test Architecture

`tests/` mirrors `src/`: `grid_model_test.gd` (T01–T16), `solver_test.gd` (T17–T20, T38–T40), `save_test.gd` (T21, T24–T25, T42–T43), `ui_test.gd` (T26–T29, T41), `perf_test.gd` (T22, T30–T32). All tests construct GridModel headlessly — no SceneTree required for logic tests; scene tests use minimal stub scenes. Every test asserts via `state_key()` where possible (determinism by construction).

## 7. Unit Testing

GDD §16.2 is the authoritative unit checklist (T01–T22, preserved verbatim below); extensions T23–T45 were added by this plan for integration, edge, save, UI, accessibility, and performance coverage.

| ID | Area | Case | Expected |
|---|---|---|---|
| T01 | GridModel | Load 3×3 example (GDD §13.2) | 4 entities, correct positions/dirs |
| T02 | Validation | Bird adjacent to boundary facing it | CLEAR |
| T03 | Validation | Blocker immediately ahead | BLOCKED_AT correct cell |
| T04 | Validation | Blocker several cells ahead | Far cell reported, path scanned fully |
| T05 | Escape | Removal before rotation | Intersection cell empty when wave applies |
| T06 | Rotation | Row survivors rotate CW | Full map U→R→D→L→U verified |
| T07 | Rotation | Column survivors rotate CW | Same map, column case |
| T08 | Rotation | Row+column wave sets disjoint | No bird rotated twice (base game) |
| T09 | Rotation | Double bird in wave (flagged-off code path) | +2 applied exactly once |
| T10 | Rotation | Locked bird in wave (flagged-off code path) | Direction unchanged |
| T11 | Compass | Waves ignore it; swipe validates all 4 dirs (flagged-off path) | Correct accept/reject per direction |
| T12 | One-way tile | Flight with wind passes; against/cross blocked (flagged-off path) | Per R3 exactly |
| T13 | Undo | Snapshot/restore round-trip | Byte-equal state keys; moves restored |
| T14 | Undo | Stack empty; blocked tap pushes nothing | Button disabled; no phantom states |
| T15 | Win | Last-bird escape | board_cleared fired; empty wave no-op; no crash |
| T16 | Deadlock | Facing pair (GDD §3.7 Example 3) | deadlock_reached fired |
| T17 | Solver | Known solvable board | Path length == bird count |
| T18 | Solver | Known unsolvable board | Returns null (not timeout) |
| T19 | Solver | Determinism | Same board → identical path twice |
| T20 | Validator | Deadlocked initial layout | Rejected by §4.5 gate |
| T21 | Save | Migration v1→v3 (synthetic fixtures); corrupt file | Stars preserved; recovery ladder restores |
| T22 | Performance | 8×8, 14 birds, 500 scripted taps | ≤8 ms frame budget; no alloc spikes; 60 fps |
| T23 | Integration | Full gameplay loop (load→escape→wave→win) on scripted sequence | Signals fire in documented order; HUD accurate |
| T24 | Save | Autosave triggers (complete/settings/pause) | Save written at each trigger; content correct |
| T25 | Save | Future-version save | Known fields preserved, unknown defaulted, WARN logged |
| T26 | UI | Navigation matrix | Every screen reachable ≤3 taps; back gesture pops correctly |
| T27 | Accessibility | Direction glyphs overlay | Bold arrow renders on every bird at min cell size |
| T28 | Accessibility | Reduced motion | Shake/particles/stagger/overshoot disabled; logic timing unchanged |
| T29 | Accessibility | High contrast | Contrast script: text ≥4.5:1, objects ≥3:1 |
| T30 | Performance | Cold start on low-end device | ≤3.0 s to menu (manual, logged) |
| T31 | Performance | Install size | ≤60 MB per platform (store artifact check) |
| T32 | Performance | Memory on low-end device | ≤180 MB during gameplay |
| T33 | Device | Matrix smoke (per §19) | App boots, L1 clearable, no crash on each tier |
| T34 | Edge | Full-row escape / full-column escape | Column-only / row-only wave fires correctly |
| T35 | Edge | One-way tile beneath a bird (flagged-off path) | Occupant unaffected; crossing flights blocked correctly |
| T36 | Edge | OS font scale 120% + UI scale 115% | No truncation in any modal |
| T37 | Edge | 21:9 and 4:3 aspects | Cell size ≥44 dp; no HUD overflow |
| T38 | Solver | 1000 seeded random boards fuzz | No crash; budget respected; every SOLVED path replay-legal |
| T39 | Solver | Timeout ≠ unsolvable | solve_ex distinguishes statuses on a crafted slow board |
| T40 | Solver | Cancellation + stale-result rejection (request_id) | Results discarded on level change; no UI mutation; refund path callable |
| T41 | Edge | Restart during resolution window | Input locked; window completes; then restart applies |
| T42 | Save | Write interrupted mid-flush | Atomicity: old save intact (tmp discarded) |
| T43 | Save | Migration chain on synthetic v1/v2 fixtures | Chain runs forward-only; failure → recovery ladder, never partial |
| T44 | Gameplay | Deadlock screen vs validator gate | Runtime deadlock screen fires mid-level; initial-state deadlock is impossible in shipped data |
| T45 | Feature flags | Post-MVP surfaces hidden in MVP build | Hint button hidden; no ad/IAP code paths reachable |

Note on T09–T12: these exercise GridModel's merged-but-flagged special-entity code (GDD §18.2: rules may merge early; content debuts later). They are MVP-required because they prove R7 correctness without shipping content.

## 8. Integration Testing

Pairs exercised (GDD §16.1 layer 3): GridModel↔GameController (signal ordering per [TDD.md](TDD.md) §28); GridModel↔BoardView (wave payload → animation); GameController↔RotationController/AnimationCoordinator (unlock ≤550 ms); LevelManager↔LevelData (strict validation); SolverService↔worker thread (snapshot in, deferred result out); SaveManager↔progression (unlock states); ScreenManager↔Gameplay (transitions, overlays); AudioManager↔events (cue triggers). T23 is the umbrella integration test; T40 covers worker integration; T24–T25 cover save integration.

## 9. Gameplay Testing

Scripted full-level plays on canonical boards (GDD §3.7 Example 1 step-by-step, including the blocked taps) asserting exact intermediate boards; deadlock-entry and recovery scripts (Example 3 → undo restores; restart clears); win-path script verifying "Rescued X/N" throughout; coach-mark appearance rules (L1–L3 only). Manual playtest protocol at M4: 5 external playtests, 90% W1 clear-rate target (GDD M4 exit criterion).

## 10. Solver Verification

- Canonical boards: GDD §3.7 Examples 1–3 (solvable in 4 moves; solvable; unsolvable-pair as a *reachable* mid-level state).
- Path legality: every SOLVED path is replayed through GridModel and must clear the board in exactly N moves (T17, T38) — the solver is checked against execution, not against itself.
- Independent cross-check **[PROPOSED]**: a small brute-force reference implementation (separate from the memoized DFS, in test code only, boards ≤5 birds) enumerates all move sequences and must agree on solvable/unsolvable for every fuzz case — prevents a memoization bug from proving a wrong verdict.
- Status contract: SOLVED/UNSOLVABLE/TIMEOUT/INVALID_INPUT/INTERNAL_ERROR distinct (T39); timeout levels never published (validator gate).
- Determinism (T19); visited-state/memoization sanity (hash uniqueness asserted in fuzz); max bird count 14 within 10 s budget (T22 companion); randomized valid boards, seeded (T38: 1000 boards, no crash, budget respected).
- Budget compliance: validation 10 s, nightly 60 s, Tier-3 2000 ms (Post-MVP) — measured, not assumed (GDD §5.4).

## 11. Level Validation Testing

The pipeline itself is under test: gate behaviors per GDD §4.5 (schema strict rejects unknown fields; initial-deadlock rejection T20; DS band ±10; teaching branching ≥2; uniqueOrder counting; 14-bird/8×8 caps). Validation blocks must be rejected when hand-edited (CI writes them, GDD §13.1). Nightly re-run produces the regression report (per-level solver ms + visited states).

## 12. UI Testing

Screen inventory per [FSD.md](FSD.md) §33: navigation matrix (T26), node states on Level Select, overlay behaviors (pause auto-open on focus loss, deadlock buttons, Level Complete buttons), settings instant-apply, locked-level wiggle, empty-state pattern. Widget-level: star_row, token_badge (flag hidden MVP), coach_mark dismissal by any tap.

## 13. Animation Testing

Assert documented durations and the 550 ms window (GDD §8.1–8.2): escape 280 / wave 250 (stagger capped per DEC-006) / settle 20; blocked shake 150 ms 3-oscillation ±6 px; idle bounce 1600 ms loop; star pop 400 ms elastic 200 ms stagger; undo crossfade 120 ms; UI transition 180 ms fade + 12 px slide. Reduced-motion variants halve durations and remove shake/particles/stagger/overshoot with logic timing unchanged (T28). Input unlock timing verified on-device (T22).

## 14. Save/Load Testing

Round-trip equality of progress after save→kill→launch; autosave triggers (T24); atomicity under interrupted writes (T42: kill between tmp-flush and rename — old save intact); recovery ladder (T21: corrupt json → bak → defaults; `save.corrupt` retained; honest toast E-004/E-005); future-version handling (T25); reset progress keeps purchase entitlements (Post-MVP). In-progress boards are NOT persisted: quit mid-level → relaunch starts the level fresh (assert).

## 15. Migration Testing

Synthetic v1/v2 fixtures (per DEC-005) run through the forward-only chain (T43): stars/unlocks preserved; unknown fields defaulted with WARN; malformed fixture → recovery ladder, never a partial write. No real legacy saves exist (no shipped build precedes v3) — fixtures are the only migration evidence and are version-controlled under `tests/fixtures/`.

## 16. Threading Testing

Worker never mutates the active model: assert `export_snapshot()` deep-clones (mutation of the live model during a solve does not affect an in-flight request, and vice versa). Stale-result rejection by request_id (T40): change level/restart mid-compute → result discarded, refund path fires (Post-MVP), no UI mutation. Cancellation: cooperative flag checked every expansion; cancellation returns promptly (<50 ms after flag). call_deferred delivery: results never touch the SceneTree off-thread (asserted by a thread-guard in dev builds).

## 17. Performance Testing

Method: scripted 8×8/14-bird tap sequences (T22) under the headless profiler for logic (≤0.5 ms/op, zero per-frame allocations, FX pool fixed 128); on-device measurement for fps/battery/boot/load/memory per GDD §14.3 targets (T30–T32 + manual logs). Frame-budget rule: logic + view <8 ms at 60 fps on the low-end device (GDD §14.4). No performance number is claimable without a recorded measurement on the target tier.

## 18. Memory Testing

T32 (≤180 MB low-end gameplay), plus: particle pool bounded at 128; screens freed on pop; bird nodes freed on escape/exit; solver `failed` set discarded per call (GDD §12.6); no leak growth over a 2-hour soak across levels (recorded in device logs).

## 19. Device Compatibility

Matrix (GDD §16.5 — targets; a device is only "tested" when a log entry with build hash, date, and result exists):

| Tier | Representative | Focus |
|---|---|---|
| Android low | 2 GB / Android 8 (Go class) | Boot ≤3 s, memory ≤180 MB, 30 fps floor |
| Android mid | 4 GB / Android 11 (Pixel 4a class) | 60 fps, thermals |
| Android high | Android 14 flagship | Headroom, 120 Hz capped at 60 |
| iOS low | iPhone SE 2nd gen / iOS 15 | Small screen, touch targets ≥48 dp |
| iOS mid | iPhone 12 / iOS 17 | Baseline performance targets |
| iOS high | iPhone 15 / iOS 18 | Polish verification |

Resolutions 720×1480 → 1440×3200; aspects 16:9–21:9 + 4:3 tablets letterboxed portrait (supported, not optimized — scope note per GDD §16.5). Interruption tests: calls, notifications, backgrounding during resolution window, low-memory kills. Airplane mode: identical behavior (MVP).

## 20. Accessibility Testing

Checklist verification per GDD §15.1: glyph overlay legibility at minimum cell size (T27); high-contrast ratios by script (T29); reduced-motion behavior (T28); haptics toggle; touch-target audit ≥48 dp / cells ≥44 dp on the smallest device (T37 companion); one-handed reach (primary actions bottom 60%); muted playthrough completable end-to-end; OS font scale 120% + UI scale 115% without truncation (T36); color-independence review (shape twins for every state) and deuteranopia/protanopia simulation pass on final palette.

## 21. Regression Testing

Every PR: full unit suite + full-catalog validation (fast budgets). Nightly: 60 s/level re-validation + regression report. Release: full matrix re-run + edge matrix (GDD §16.4) executed and documented. Fixed bugs get a reproducing test before closure (recorded in [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md)).

## 22. CI Quality Gates

1. `godot --headless --script tests/run_all.gd` → exit 0 (T01–T45).
2. Level validation over the entire catalog green (all §4.5 gates; validation blocks CI-written).
3. Style: gdlint/gdformat clean **[PROPOSED: DEC-009]**.
4. Android export dry-run succeeds; iOS build verification requires macOS runner (external dependency, Phase 9).
5. Release builds cut only from green tags (GDD §16.3). PRs touching `src/core` or `data/levels` MUST run gates 1–2.

## 23. Release Acceptance

Gates with observable verification (GDD §16.6 + §18.1):

| Gate | Criteria | Evidence |
|---|---|---|
| Development completion | All T01–T45 green; catalog green | CI log on tag |
| MVP acceptance (M7) | 18.1 feature criteria; T22 on-device; reduced-motion verified; 60 fps mid-tier | Device log + profiler capture |
| Beta acceptance | Crash-free ≥99.5%; ANR <0.47%; edge matrix documented; 5 playtests ≥90% W1 clear | Beta telemetry + playtest reports |
| Store submission | Privacy/data-safety/rating complete; screenshots in launch languages; AAB signed + pre-launch clean; TestFlight complete | Store consoles |
| Post-launch watch | 72 h monitoring: crashes, reviews triaged, level funnel (v1.2) | Dashboards |

## 24. Known Risks

iOS CI requires macOS runner + Apple account (external dependency); GUT timing asserts are wall-clock sensitive → use generous bounds and repeat runs; solver fuzz boards must be *valid* (schema-sane) or the fuzz tests the validator, not the solver; manual matrix evidence discipline is the weakest link — enforce the log template.

## 25. Test Reporting

CI: per-run artifact with pass/fail per test ID + full-catalog validation report. Device runs: one log entry per device per build (device, OS, build hash, tester, results per T-ID, notes). All release-gate evidence is archived with the release tag. Failures are recorded honestly in [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md); a test never counts as passed without an execution record.

## 26. Requirement Traceability Matrix

Representative mapping (full FR list in [PRD.md](PRD.md) §15; phases in [roadmap.md](roadmap.md); tasks in [CHECKLIST.md](CHECKLIST.md)):

| Requirement | Source | Implementing module | Test | Phase | Task |
|---|---|---|---|---|---|
| FR-004 validation | GDD §3.3 R3, §3.5 | GridModel | T02–T04 | P1 | TASK-03x |
| FR-006 wave | GDD §3.3 R6, §3.6 | GridModel | T06–T08 | P2 (M2) | TASK-04x |
| FR-010 undo | GDD §3.9, §10.3 | GridModel/GameController | T13–T14 | P2 | TASK-06x |
| FR-016 stars | GDD §4.4 | SaveManager | AC-S, T24 | P6 | TASK-13x |
| FR-023–027 save | GDD §14.1–14.2 | SaveManager | T21, T24–T25, T42–T43 | P6 | TASK-13x |
| FR-031–034 a11y | GDD §15.1 | Settings/views | T27–T29, T36–T37 | P7 | TASK-17x |
| FR-035 window | GDD §8.2 | AnimationCoordinator | T22 | P5/P7 | TASK-15x |
| FR-036–039 solver | GDD §5.3–5.5 | SolverService | T17–T20, T38–T40 | P3 | TASK-08x |
| FR-040 levels | GDD §4.5, M4 | data/levels | LV gates, T20 | P4 | TASK-10x |
| FR-041 offline | GDD §12.7 | project config | T33 | P0/P9 | TASK-01x |
| NFR-001..007 perf | GDD §14.3 | all | T22, T30–T32 | P7/P8 | TASK-18x |
| DEC-003 solver contract | TDD §38.1 | SolverService | T39 | P3 | TASK-08x |

GDD test IDs T01–T22 are normative and preserved unchanged (GDD §16.2); T23–T45 are plan extensions.
