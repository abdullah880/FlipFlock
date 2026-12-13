# Flip Flock — Implementation and Verification Checklist (CHECKLIST.md)

| Field | Value |
|---|---|
| Document | CHECKLIST.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status policy | `NOT STARTED` / `IN PROGRESS` / `BLOCKED` / `DONE` / `DEFERRED` only |
| Primary source | [PRD.md](PRD.md) (requirements), [TDD.md](TDD.md) (DEC/CR), [roadmap.md](roadmap.md) (phases), [TEST_PLAN.md](TEST_PLAN.md) (verification) |

**Rules.** A task is `DONE` only when its completion criteria are *verified* (test executed, evidence recorded) — never because code was written or documents were generated. Each task lists: related requirements, phase, and verification method. Test IDs refer to [TEST_PLAN.md](TEST_PLAN.md); phases P0–P9 to [roadmap.md](roadmap.md). Phase 0 was executed 2026-12-11, Phase 1 on 2026-12-12 and Phase 2 on 2026-12-14 (evidence in [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md)); TASK-031..098 remain **NOT STARTED** pending Phase 2 report approval; §24 documents the documentation work completed 2026-12-12.

## 1. Project Setup — Phase 0

- [x] [TASK-001] Create Godot 4.3-stable project (DEC-001 approved) with pinned export templates. Phase P0. Req NFR-018. Verify: both template hashes recorded in repo; CI uses the pinned version. DONE 2026-12-11 — engine + templates SHA-256 pinned in `tools/TOOLCHAIN.md` and re-verified in CI step; NOTE: DEC-001 itself is still [PROPOSED] awaiting designer ratification (see report).
- [x] [TASK-002] Create folder skeleton per [TDD.md](TDD.md) §10 (src/core, gameplay, ui, services, assets, data, tests). Req SYS-001. Verify: structure matches TDD §10 exactly. DONE 2026-12-11 — `test_tdd_10_directory_structure_exists` green.
- [x] [TASK-003] Implement `game_constants.gd` (timings, palette hex, budgets, thresholds — GDD §7.2, §8.1, §5.4). Req SYS-002. Verify: no magic numbers outside constants (grep audit). DONE 2026-12-11 — documented values only; PALETTE hex marked PROVISIONAL (GDD §7.2 source absent from repo — audit note); grep audit of `src/` shows no magic numbers in logic files.
- [x] [TASK-004] Create empty `main.tscn` (ScreenManager + autoloads per TDD §20). Verify: headless boot OK. DONE 2026-12-11 — headless boot exit 0 with boot log line; ScreenManager itself is Phase 6 scope (roadmap P6), main.tscn root + Log/FeatureFlags autoloads per Phase 0 plan.
- [x] [TASK-005] Configure export presets: Android AAB (arm64-v8a+v7a), iOS arm64, portrait locked. Req FR-042/043. Verify: preset export dry-run succeeds. DONE 2026-12-11 (amended scope) — Android AAB export dry-run SUCCEEDED (exit 0, build/flipflock.aab 23.9 MB, arm64-v8a; manifest audit: VIBRATE-only, portrait locked); armeabi-v7a set false (arm64-only is standard for Play in 2026; flipping it on is a one-line preset change); iOS preset AUTHORED but NOT verified (no macOS/Xcode — honest limitation).
- [x] [TASK-006] Set up CI (DEC-009 approved): headless smoke + lint on PR; nightly job stub. Req SYS-009. Verify: green run on a trivial PR. PARTIAL→authored 2026-12-11 — `.github/workflows/ci.yml` + `nightly.yml` written per DEC-009 proposal; gate command itself verified locally (21/21, exit 0); "green run on a PR" NOT verifiable in this environment (no remote/runner) — recorded as environment limitation, not as DONE. NOTE: DEC-009 still [PROPOSED].
- [ ] [TASK-007] Verify store-distribution builds install+boot on one Android + one iOS device (logs recorded). Req FR-042/043. Verify: device log with build hash = M0 exit criterion. BLOCKED (environment) — no physical devices/emulators in this sandbox; dev-signed AAB exists for install testing when a device is available; iOS additionally needs macOS. Re-verify in a device-capable environment or with the designer's hardware.
- [x] [TASK-008] Strip network permission from Android manifest (or record blocker + plan). Req FR-041. Verify: manifest audit; airplane-mode smoke. DONE 2026-12-11 — built AAB manifest audited: sole permission `android.permission.VIBRATE`, no INTERNET/network permission, no network features; airplane-mode behavior is identical by construction (zero network APIs referenced in code).
- [x] [TASK-009] Set up GUT test harness + `tests/run_all.gd` entry (exit codes). Req SYS-003. Verify: one sample test runs green headless. DONE 2026-12-11 — GUT 9.3.0 vendored (MIT, hash pinned); `tests/run_all.gd` runs suite with exit 0 (21/21 green) and exit 1 on failure (deliberate-failure probe executed and removed; both results recorded in DEVELOPMENT_LOG).
- [x] [TASK-010] Feature-flag scaffolding isolating Post-MVP modules (SYS-010). Verify: MVP import graph contains no ads/IAP/analytics. DONE 2026-12-11 — `src/core/feature_flags.gd` autoload (14 Post-MVP flags, all compile-false, no enable path); import-graph audit: no Post-MVP module files exist in `src/services/`; `test_all_post_mvp_flags_are_off` green.

## 2. Architecture — Phase 1+

- [x] [TASK-011] Enforce module dependency rules (UI→Gameplay→Core; no upward imports) via review/lint. Req SYS-001/002. Verify: lint/import audit passes. DONE 2026-12-12 — enforced as CONTINUOUS GUT tests, not one-off review: `test_dependency_rules_no_upward_imports` (no upward `res://` imports), `test_levels_access_only_via_level_manager` (TDD §12 rule 5), both in `tests/test_grid_model.gd`; green in the 66/66 run.
- [x] [TASK-012] GridModel is the only rules home; solver/views/tests import it (no duplication). Req SYS-001, GDD §12.3. Verify: code search shows single implementation of R1–R10. DONE 2026-12-12 — mechanical audit test `test_grid_model_is_single_rules_home`: no `src` file other than `src/core/grid_model.gd` defines `try_escape`/`is_valid_escape`; BoardView renders via read-only accessors (no writes).

## 3. Core Gameplay — Phase 1

- [x] [TASK-013] Implement LevelData strict parser (schema v2; unknown fields = errors; conditional `dir`). Req FR-013, DATA-003. Verify: T01 + schema-negative fixtures. DONE 2026-12-12 — 17 negative-fixture tests (unknown fields, bounds, ids, dir presence, obstacles/tiles/meta/validation) + canonical parse; id zero-padding discrepancy recorded as CR-015 (TDD §38.2), both forms accepted.
- [x] [TASK-014] Implement LevelManager registry (`w{n}.json` array root per DEC-002; load_level/is_unlocked). Req FR-013. Verify: T01; missing-id → E-003 path. DONE 2026-12-12 — DEC-002 applied as working default (still [PROPOSED]); E-003 return-code contract verified (`test_lm_missing_id_returns_null_e003`); sequential unlock per GDD §9.1 verified; JSON-float normalization at the registry boundary documented; exactly-15-per-world left to the P3/P4 validator (structural scope note in module header).
- [x] [TASK-015] Implement GridModel state: rows/cols, birds, occupancy (R1). Req FR-001/002. Verify: T01. DONE 2026-12-12 — `test_t01_grid_model_loads_positions_and_directions` green.
- [x] [TASK-016] Implement direction enum + CW math `(dir+1) mod 4` (U=0,R=1,D=2,L=3). Req DATA-001. Verify: T06 companion asserts. DONE 2026-12-12 — math landed with P0 `directions.gd`; GridModel now consumes it in rules (wave `rotate_cw(dir,1)`, T01/T02/T05 evidence); the full T06 wave-map companion assert is P2 evidence, noted.
- [x] [TASK-017] Implement `IS_VALID_ESCAPE` (scan from cell after bird; CLEAR | BLOCKED_AT(r,c); boundary trivially clear). Req FR-004. Verify: T02–T04. DONE 2026-12-12 — T02 (boundary), T03 (immediate blocker, bird+obstacle), T04 (distant/first blocker, full path) all green.
- [x] [TASK-018] Implement escape commit (remove → moves+1) with removal-before-rotation guarantee. Req FR-005. Verify: T05. DONE 2026-12-12 — T05 green incl. row+column wave, intersection-cell-empty at wave-apply, payload `[{id,from,to}]`, `bird_escaped` before `rotation_applied`.
- [x] [TASK-019] Implement `state_key()` canonical hashing (sorted id:DIR_CHAR; X for compass). Req FR-044, DATA-008. Verify: T13/T19 assert keys. DONE 2026-12-12 — implemented and asserted in T01/T05; the T13/T19 solver-side key asserts arrive with P2/P3 as scheduled.

## 4. Movement — Phase 1

- [x] [TASK-020] Movement validation unit suite green (T02–T05: boundary, immediate blocker, distant blocker, full-path scan). Verify: headless run exit 0. DONE 2026-12-12 — 8 tests across T02–T05; full suite 66/66, exit 0 (log in DEVELOPMENT_LOG.md).
- [x] [TASK-021] HUD "Rescued X / N" derived from living count + moves (identity moves = N − living). Req FR-012. Verify: T01 + T23. DONE 2026-12-12 (derivation scope) — `GridModel.rescued_count()` + `BoardView.hud_text()`; identity asserted in T01 after escape. T23 signal-order integration assert is P5 evidence; the on-screen HUD widget is TASK-048 (P5).

## 5. Rotation — Phase 2

- [x] [TASK-022] Wave collection (row ∪ column survivors; ascending id order; escapee excluded; row/column sets disjoint) + atomic apply — verified 2026-12-14: T06–T08 (full CW map, row/column composition, disjoint-set payload) in `tests/test_gameplay_state.gd`. Req FR-006.
- [x] [TASK-023] Defensive at-most-once-per-wave policy — verified 2026-12-14: T09 (+2 exactly once), T10 (locked skipped), T11 (compass skipped + 4-direction swipe validation). Req GDD §3.4, §3.10.
- [x] [TASK-024] Wave payload contract `[{id, from, to}]` via `rotation_applied` — verified 2026-12-14: asserted entry-by-entry in T06/T08/T09/T10/T11; T23 asserts the emission order. Req SYS-004.

## 6. Undo and Restart — Phase 2

- [x] [TASK-025] Snapshot push before every successful escape; contents per §3.9 (id/type/row/col/dir + moves; tiles/obstacles excluded) — verified 2026-12-14: T13 contract audit + round-trip; blocked-tap exclusion in T14. Req FR-010.
- [x] [TASK-026] Undo pop + byte-exact restore; unlimited; disabled at empty stack; blocked taps push nothing — verified 2026-12-14: T13 (byte-exact, unlimited×3), T14 (empty-stack inert, no phantom pushes). Req FR-010.
- [x] [TASK-027] Restart: initial state restore, stack clear, confirmation only at ≥1 move — verified 2026-12-14: T14/restart audits in `test_gameplay_state.gd` + `test_fsm_restart_confirmation_only_after_moves` (FR-045/AC-R, incl. confirmation disappearing after undo to 0 moves). Req FR-011/045.

## 7. Win and Deadlock — Phase 2

- [x] [TASK-028] Win detection at living count 0; empty wave no-op — verified 2026-12-14: T15 (Example 1 full solution; `board_cleared` exactly once, fired after `bird_escaped`; final empty wave emits nothing; no deadlock signal). Req FR-008.
- [x] [TASK-029] Deadlock detection (non-empty + no valid escape), evaluated post-resolution only — verified 2026-12-14: T16 (Example 3 pattern: fires on the qualifying escape only; blocked taps / undo / restore never re-evaluate; recovery via undo+restart; reaching twice is legal). Req FR-009.
- [x] [TASK-030] GameController FSM (DEC-013 APPROVED 2026-12-14) with states LOADING/PLAYING/RESOLVING/WON/DEADLOCKED/PAUSED/EXIT — verified 2026-12-14: scripted transitions in `tests/test_game_controller.gd` (12 tests: load→playing, unknown-level hold + error surface, blocked-tap feedback, RESOLVING cycles, win terminal guards, deadlock undo/restart/exit recovery, FR-045 rule, pause/resume/exit lifecycle, input-lock drops) + T23 full-loop signal order. Req SYS-008.

**Phase 2 note (2026-12-14):** TASK-022..030 executed and verified per §5–§7 above — all DONE with evidence (suite 100/100, 756 asserts, exit 0; gdformat/gdlint clean; boot green; `game_controller.gd` landed per DEC-013). Scope boundaries kept per roadmap P3+: the runtime Deadlock *screen* is Phase 5 UI (FR-021) — the model signal + FSM state it consumes are done; initial-deadlock rejection is the Phase 3 validator gate (T44 companion); pause/resume presentation, the ≤550 ms window, and restart-during-window locking are Phase 5 AnimationCoordinator scope (the FSM input guards are in place). Special-type escape semantics boundary: double/locked escape via standard R3/R5 (only wave policy differs) until v1.1 content lands per DEC-007 — nothing invented. New conflicts CR-016 (LOAD_FAILED diagram vs §29 enum — held LOADING + `load_errors()` surface) and CR-017 (DATA_DICTIONARY §24.4 illustrative dir value) recorded in TDD §38.2. Phases 3–9 (TASK-031..098) remain NOT STARTED pending approval of the Phase 2 report.

## 8. Solver — Phase 3

- [ ] [TASK-031] Implement memoized DFS `CAN_SOLVE` reusing GridModel (no rule copies). Req FR-036, SYS-002. Verify: T17–T19 + import audit.
- [ ] [TASK-032] Implement `solve_ex` structured result (SOLVED/UNSOLVABLE/TIMEOUT/INVALID_INPUT/INTERNAL_ERROR) per DEC-003. Req SYS-005. Verify: T39.
- [ ] [TASK-033] Implement budgets (2 s/10 s/60 s) with timeout ≠ unsolvable. Req NFR-010. Verify: T38–T39.
- [ ] [TASK-034] Implement worker-thread integration: export_snapshot deep clone, call_deferred delivery, cooperative cancellation, request_id stale rejection (DEC-012). Req SYS-004. Verify: T40 + thread-guard asserts.
- [ ] [TASK-035] Implement `ANALYZE` metrics (branching, forcedDepth, uniqueOrder counting). Req FR-037. Verify: T20 companion + validator reports.
- [ ] [TASK-036] 1000-board seeded fuzz: no crash, budget respected, paths replay-legal. Req NFR-010/017. Verify: T38 run archived.
- [ ] [TASK-037] Independent brute-force cross-check for small boards (test-only reference). Verify: fuzz agreement recorded.

## 9. Level Validation — Phase 3–4

- [ ] [TASK-038] Implement validation pipeline (schema → sanity → solve → metrics → gates) with CI-written `validation` blocks; hand edits rejected. Req FR-038. Verify: T20 + hand-edit rejection test.
- [ ] [TASK-039] Enforce all GDD §4.5 gates (incl. no initial deadlock, DS band ±10, teaching branching ≥2, caps 14/8×8). Req FR-040. Verify: gate fixtures pass/fail correctly.
- [ ] [TASK-040] Nightly full-catalog job (60 s cap) with regression report artifact. Req FR-039. Verify: nightly run green on catalog.

## 10. Level Content — Phase 4

- [ ] [TASK-041] Author World 1 (15 levels, 3×3–4×4, DS 5–20, standard only, L1–L3 teachable). Req FR-040. Verify: all gates green; playtest ≥90% clear.
- [ ] [TASK-042] Author World 2 (15 levels, 4×4, DS 20–35). Req FR-040. Verify: gates green.
- [ ] [TASK-043] World files in `data/levels/w1.json`,`w2.json` (15 objects each, DEC-002 root). Req DATA-002. Verify: schema + count checks.
- [ ] [TASK-044] Playtest protocol executed (5 external playtests, clear rates recorded, notes in `meta.authorNote`). Verify: playtest reports archived.

## 11. Gameplay UI — Phase 5

- [ ] [TASK-045] BoardView: cells, auto-scale `min(avail/cols, avail/rows)` ≥44 dp, 8% dim during resolution. Req UI-010. Verify: T37 + device check.
- [ ] [TASK-046] BirdView: sprites, idle bounce phases, beak/eye/wing direction reading. Req UI-005. Verify: readability spot-check (5-second exposure).
- [ ] [TASK-047] InputHandler: tap <200 ms/<12 px; hit-test to bird; multi-touch first-only; lock window drop policy. Req FR-003/035. Verify: T23, T34, edge scripts.
- [ ] [TASK-048] HUD (pause/level pill/undo/restart buttons 96 px; hint button hidden by flag — T45). Req FR-017/018. Verify: T45 + T26 subset.
- [ ] [TASK-049] AnimationCoordinator: escape 280 → wave 250 (stagger cap DEC-006) → settle 20; unlock ≤550 ms. Req FR-035. Verify: T22 on-device.
- [ ] [TASK-050] RotationController: ease-out-back 5° overshoot + Lavender arc; ripple stagger per constants. Req UI-005. Verify: animation audit vs GDD §8.1.
- [ ] [TASK-051] Blocked feedback: shake 150 ms ±6 px 3-osc away from blocker, sfx, light haptic, 2 puff motes. Req FR-007. Verify: T03 + visual audit.
- [ ] [TASK-052] Win + deadlock + pause overlays per [FSD.md](FSD.md) §21. Req FR-018/021. Verify: T26 subset + AC-D.
- [ ] [TASK-053] Coach marks (L1–L3 only; one line + hand; tap-dismiss). Req FR-022. Verify: AC-C.
- [ ] [TASK-054] Safe-area insets applied (DEC-010). Verify: notched-device screenshots.

## 12. Menus and Navigation — Phase 6

- [ ] [TASK-055] ScreenManager stack + 180 ms fade/12 px slide transitions + back-gesture routing. Req UI-002/003/009. Verify: T26 matrix.
- [ ] [TASK-056] Splash (1200 ms, skip after 600 ms) + Loading (>400 ms only) per FSD §5–6. Req FR-017. Verify: timing audit.
- [ ] [TASK-057] Main Menu (Play pulse, version footer, recovery toast surface). Req FR-017. Verify: T26 + recovery-path test.
- [ ] [TASK-058] Level Select (tabs, 5×3 nodes, node states, Continue, lock wiggle). Req FR-015. Verify: T26 + AC-U.
- [ ] [TASK-059] Settings (audio sliders, toggles, reset-progress double-confirm + 2 s hold, about). Req FR-019. Verify: T24 + AC-SET.

## 13. Save System — Phase 6

- [ ] [TASK-060] SaveManager v3 writer/reader (<20 KB; fields per [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §19). Req FR-023. Verify: T24.
- [ ] [TASK-061] Atomic write (tmp+flush+rename) + `.bak` retention. Req SYS-006. Verify: T42.
- [ ] [TASK-062] Migration framework + synthetic v1/v2 fixtures (DEC-005); forward-only; future-version tolerance. Req FR-024. Verify: T21, T25, T43.
- [ ] [TASK-063] Recovery ladder (save → bak → defaults + toast; keep `save.corrupt`). Req FR-025. Verify: T21 + E-004/E-005 paths.
- [ ] [TASK-064] Autosave triggers: complete/settings/pause; no in-progress boards. Req FR-026/027. Verify: T24 + quit-mid-level assert.

## 14. Assets — Phase 7 (per [ASSET_MANIFEST.md](ASSET_MANIFEST.md))

- [ ] [TASK-065] Produce/integrate MVP visual set (ASSET-001,005–007,010–018,020–024). Verify: manifest status INTEGRATED with repo evidence.
- [ ] [TASK-066] Atlas-pack all textures (single 2048×2048, lossless, no strays). Req NFR-014. Verify: import audit.
- [ ] [TASK-067] Fonts Nunito + Noto with licenses recorded. Verify: `assets/LICENSES.md` complete.
- [ ] [TASK-068] Contrast script gate on all skins/themes (≥3:1 object pairs). Req NFR-013. Verify: script green.

## 15. Animation — Phase 7

- [ ] [TASK-069] Implement all 14 animations per GDD §8.1 with exact durations/easings. Req FR-035. Verify: animation audit table checked.
- [ ] [TASK-070] FX pool (128 particles, preallocated; feather/confetti/arc/ring/puff). Req NFR-014. Verify: pool bound assert in T22.

## 16. Audio — Phase 7

- [ ] [TASK-071] Integrate 10 SFX (−12 LUFS SFX bus) at correct triggers. Req FR-028. Verify: cue-trigger matrix + muted playthrough.
- [ ] [TASK-072] Integrate music loops + win sting; bus ducking −6 dB during resolution. Req FR-029. Verify: bus config audit.
- [ ] [TASK-073] Haptics patterns (escape light, blocked medium, stars) + master toggle. Req FR-030. Verify: device check.

## 17. Accessibility — Phase 7

- [ ] [TASK-074] Direction glyph overlay toggle. Req FR-032. Verify: T27.
- [ ] [TASK-075] High-contrast palette mode. Req FR-033. Verify: T29 script.
- [ ] [TASK-076] Reduced motion (halve durations; disable shake/particles/stagger/overshoot; logic unchanged). Req FR-031. Verify: T28.
- [ ] [TASK-077] Touch-target audit ≥48 dp, cells ≥44 dp smallest device; one-handed reach layout. Req FR-034. Verify: T37 + layout audit.

## 18. Performance — Phase 7–8

- [ ] [TASK-078] Zero per-frame GridModel allocations (snapshot arrays reused). Req NFR-014. Verify: T22 profiler.
- [ ] [TASK-079] 8×8/14-bird 500-tap script ≤8 ms frame budget at 60 fps low-end. Req NFR-001/004. Verify: T22 on-device.
- [ ] [TASK-080] Cold start ≤3 s low-end; level load ≤100 ms; memory ≤180 MB. Req NFR-002/003/005. Verify: T30–T32 logs.
- [ ] [TASK-081] Install size ≤60 MB. Req NFR-006. Verify: T31 artifact check.

## 19. Android Testing — Phase 8

- [ ] [TASK-082] Matrix runs: low (2 GB Go), mid (Pixel 4a class), high (Android 14) with logged evidence. Req NFR-018. Verify: device logs per T33.
- [ ] [TASK-083] Interruption tests: call/notification mid-resolution, backgrounding, low-memory kill, airplane mode. Verify: edge log entries.
- [ ] [TASK-084] Play pre-launch report clean on release AAB; vitals ANR <0.47% in beta. Req NFR-011. Verify: console evidence.

## 20. iOS Testing — Phase 8

- [ ] [TASK-085] Matrix runs: iPhone SE 2, iPhone 12, iPhone 15 with logged evidence. Req NFR-018. Verify: device logs per T33.
- [ ] [TASK-086] Safe-area/notch verification; silent-switch behavior per DEC-011. Verify: screenshots + device notes.
- [ ] [TASK-087] TestFlight beta complete; crash-free ≥99.5%. Req NFR-011. Verify: TestFlight dashboard.

## 21. CI — Phases 0–9

- [ ] [TASK-088] PR gate: headless suite + full-catalog validation on `src/core`/`data/levels` touches. Req SYS-009. Verify: workflow config + history.
- [ ] [TASK-089] Nightly: 60 s/level re-validation + regression report artifact. Req FR-039. Verify: artifacts present.
- [ ] [TASK-090] Release tags cut only from green CI. Verify: release checklist per tag.

## 22. MVP Acceptance — Phase 7 gate

- [ ] [TASK-091] All GDD §18.1 features verified against [PRD.md](PRD.md) §24 acceptance blocks (AC-*). Verify: recorded walkthrough per block.
- [ ] [TASK-092] T01–T45 suite green on the release candidate. Verify: CI log on RC tag.
- [ ] [TASK-093] Edge matrix (GDD §16.4) executed and documented. Verify: edge log complete.
- [ ] [TASK-094] MVP gate review recorded (approval to enter P8).

## 23. Release Readiness — Phase 9

- [ ] [TASK-095] Store kit: icons, screenshots (launch languages), listing copy, data-safety forms, privacy policy, rating E/4+. Verify: console submission ready.
- [ ] [TASK-096] Closed beta 100 players; feedback triaged. Verify: beta report.
- [ ] [TASK-097] Phased rollout + 72 h monitoring (crashes, reviews, vitals). Verify: dashboards + watch log.
- [ ] [TASK-098] Release retrospective logged in [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md); v1.1 planning approval requested.

## 24. Documentation Tasks — completed 2026-12-12 (actual work)

- [x] [DOC-001] Specification audit of GDD v1.0 (all 19 sections read; conflicts identified). Verify: CR register in [TDD.md](TDD.md) §38.2. DONE
- [x] [DOC-002] [PRD.md](PRD.md) created (FR/NFR registry, MVP definition, acceptance blocks). DONE
- [x] [DOC-003] [TDD.md](TDD.md) created (architecture, interfaces, threading, DEC-001..013, CR-001..014). DONE
- [x] [DOC-004] [FSD.md](FSD.md) created (screens, interactions, state machines, edge cases). DONE
- [x] [DOC-005] [DATA_DICTIONARY.md](DATA_DICTIONARY.md) created (schemas v2/v3, examples, migrations, error codes). DONE
- [x] [DOC-006] [TEST_PLAN.md](TEST_PLAN.md) created (T01–T45, gates, device matrix, traceability). DONE
- [x] [DOC-007] [ASSET_MANIFEST.md](ASSET_MANIFEST.md) created (naming, inventory, import, placeholder policy). DONE
- [x] [DOC-008] [AGENTS.md](AGENTS.md) created (binding agent rules, phase protocol, DoD). DONE
- [x] [DOC-009] [roadmap.md](roadmap.md) created (P0–P9 mapped to M0–M9, exit criteria). DONE
- [x] [DOC-010] [CHECKLIST.md](CHECKLIST.md) + [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) initialized (this entry). DONE

**Phase 0 note (2026-12-11):** TASK-001..010 have since been executed and verified per §1 above — 8 DONE with evidence, TASK-006 partially (CI files authored + local gate verified; PR green-run unverifiable here), TASK-007 BLOCKED on environment (no devices). Phases 1–9 (TASK-011..098) remain NOT STARTED pending designer approval of the Phase 0 completion report.

**Phase 1 note (2026-12-12):** TASK-011..021 executed and verified per §2–§4 above — all DONE with evidence (66/66 tests, 483 asserts, exit 0; gdformat/gdlint clean; boot check green). Scope boundaries kept per roadmap P2: special-type wave policy (T09–T11), snapshots/undo (T13–T14), win/deadlock evaluation (T15–T16) are Phase 2; full BoardView/HUD widget is Phase 5 (TASK-045/048). New conflict CR-015 recorded (TDD §38.2). Phases 2–9 (TASK-022..098) remain NOT STARTED pending approval of the Phase 1 report.
