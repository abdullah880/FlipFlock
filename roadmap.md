# Flip Flock — Development Roadmap (roadmap.md)

| Field | Value |
|---|---|
| Document | roadmap.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue; phase starts require explicit approval ([AGENTS.md](AGENTS.md) §17–18) |
| Primary source | GDD v1.0 §17 (M0–M9), §18 (MVP/Post-MVP), reconciled with [TDD.md](TDD.md) DEC/CR items |
| Related | [CHECKLIST.md](CHECKLIST.md) · [TEST_PLAN.md](TEST_PLAN.md) · [PRD.md](PRD.md) |

## 1. Roadmap Overview

Ten phases, P0–P9, mapped 1:1 onto GDD milestones M0–M9. Solo developer + AI agents, ~16 weeks to v1.0 launch. The plan front-loads a playable core (P1–P2) and a solver-backed content pipeline (P3–P4) so all later content inherits guaranteed solvability. The **MVP gate sits at the end of P7** (GDD §17 M7): everything before it is the shippable game; P8–P9 are hardening and release. Weeks are planning estimates only — exit criteria, not dates, are proof of completion (GDD §17).

## 2. Development Assumptions

- Godot 4.3-stable pinned at P0 (DEC-001 approved by then).
- Blocking DEC items are approved before their phase starts: DEC-013 (P2), DEC-003/004/012 (P3), DEC-002 (P4), DEC-006/010 (P5), DEC-005 (P6).
- One person + agents; store accounts (Google Play, Apple Developer) exist by P0 verification; macOS CI availability decided at P0 (external dependency for P8–P9).
- No implementation has started yet: all tasks are NOT STARTED ([CHECKLIST.md](CHECKLIST.md)).

## 3. MVP Definition

Authoritative: GDD §18.1 (reproduced in [PRD.md](PRD.md) §11) — core grid gameplay with standard birds, rotation waves, basic animations, win + MVP star rule, undo/restart, 30 levels (Worlds 1–2), screens 6.1–6.9, local save v3, solver + validation pipeline, MVP accessibility. Everything in [PRD.md](PRD.md) §12 is excluded and flag-isolated.

## 4. Phase Overview

| Phase | Weeks | Maps to | Objective | Exit criteria (testable) | Depends |
|---|---|---|---|---|---|
| P0 | 1 | M0 | Project foundation | Both store-distribution builds install and boot; CI green | — |
| P1 | 2 | M1 | Core grid model | T01–T05 pass; board view renders any level JSON | P0 |
| P2 | 1.5 | M2 | Rotation + state/recovery | T06–T10, T13–T16 pass; scripted state round-trips | P1 |
| P3 | 1 | M3 | Solver + validation | T17–T20 pass; 1000 random boards: no crash, budget respected | P2 |
| P4 | 1.5 | M4 | MVP level content | All GDD §4.5 gates pass; 5 playtests: 90% clear rate on W1 | P3 |
| P5 | 2 | M5 | Gameplay interface | Full loop playable end-to-end; ≤550 ms window on device | P2 |
| P6 | 1 | M6 | Menus + persistence | T21 passes; progress persists locally across reinstalls | P5 |
| P7 | 1.5 | M7 | Art, audio, a11y, polish | T22 passes; 60 fps mid-tier; reduced-motion verified. **MVP GATE** | P5, P6 |
| P8 | 1.5 | M8 | Hardening + QA | Crash-free ≥99.5% beta; all §16.6 criteria except store approval | P7, P4 |
| P9 | 2.5 | M9 | Release | Approved on both stores; dashboards live; 72 h post-launch watch | P8 |

Post-MVP releases (GDD §18.3): v1.1 at +4 weeks (hints, achievements, Worlds 3–4 + locked birds per DEC-007), v1.2 at +8 weeks (ads/IAP/cosmetics, dailies, Worlds 5–6 mechanics), v1.3 at +12 weeks (compass, Worlds 7–8). These are planned, not started, and MUST NOT become implicit MVP dependencies.

## 5. Phase Dependencies

```mermaid
flowchart LR
    P0[P0 Foundation] --> P1[P1 Core grid] --> P2[P2 Rotation+state]
    P2 --> P3[P3 Solver] --> P4[P4 30 levels]
    P2 --> P5[P5 Gameplay UI]
    P5 --> P6[P6 Menus+save] --> P7[P7 Polish MVP GATE]
    P5 --> P7
    P7 --> P8[P8 Hardening]
    P4 --> P8
    P8 --> P9[P9 Release]
```

Serial through P2 (the rules core), then P3–P6 may interleave in practice (GDD §17); P8 requires both P7 (polish) and P4 (content).

## 6. Detailed Phase Plans

### Phase 0 — Project Foundation (M0)

- Objective: reproducible skeleton both platforms boot.
- Scope: repo + git flow, Godot 4.3-stable project (DEC-001), folder structure ([TDD.md](TDD.md) §10), `game_constants.gd`, empty `main.tscn`, export presets (Android AAB/iOS), CI stub running headless smoke, device boot verification.
- Requirements covered: FR-042, FR-043, NFR-018, SYS-010 (flag scaffolding).
- Prerequisites: DEC-001, DEC-009 approval.
- Tasks: TASK-001..010. Expected files: `project.godot`, `main.tscn`, `src/core/game_constants.gd`, export presets, CI workflow, README.
- Deliverables: bootable signed-dev builds; green CI.
- Tests: CI smoke; manual boot logs on one Android + one iOS device.
- Exit criteria: both store-distribution builds install and boot; CI green (GDD M0).
- Risks: iOS provisioning delays → start paperwork immediately.
- Approval gate: end-of-phase report → approve P1 start.

### Phase 1 — Core Gameplay Model (M1)

- Objective: R1–R5 + validation, headless-tested.
- Scope: LevelData parser (strict v2 schema), GridModel (occupancy, directions, entities, `IS_VALID_ESCAPE`, escape/removal/moves), headless test harness, minimal board view rendering any level JSON.
- Requirements: FR-001, FR-002, FR-003, FR-004, FR-005, FR-012, FR-013, FR-044.
- Prerequisites: P0 approval; [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §10 schema frozen.
- Tasks: TASK-011..023. Files: `src/core/grid_model.gd`, `level_data.gd`, `level_manager.gd`, `tests/grid_model_test.gd`.
- Tests: T01–T05 green headless.
- Exit criteria: T01–T05 pass; board view displays any level JSON (GDD M1).
- Risks: schema edge cases → strict validator built here, reused by CI.
- Approval gate: P2 start.

### Phase 2 — Gameplay State and Recovery (M2)

- Objective: waves, snapshots, undo/restart, win/deadlock; GameController FSM.
- Scope: `APPLY_ESCAPE` wave (R6/R7 defensive policy), snapshot push/restore contract, undo stack, restart, win/deadlock detection, `game_controller.gd` state machine (DEC-013), wave signals driving a provisional view.
- Requirements: FR-006, FR-007 (blocked feedback core), FR-008, FR-009, FR-010, FR-011, FR-045; T09–T11 merged-flagged entity paths.
- Prerequisites: P1 approval; DEC-013 approval.
- Tasks: TASK-024..036. Files: `gameplay/game_controller.gd`, GridModel extensions, tests.
- Tests: T06–T10, T13–T16 pass; scripted state round-trips.
- Exit criteria per GDD M2.
- Approval gate: P3 start (P5 may also start after this phase per dependency graph).

### Phase 3 — Solver and Level Validation (M3)

- Objective: solver + validator + CI gate, proving content before P4 authors it.
- Scope: static `Solver` (memoized DFS reusing GridModel), `solve_ex` structured result (DEC-003), state hashing canonicalization, DS computation with clamped metrics (DEC-004), request_id stale rejection (DEC-012), worker-thread integration (snapshot + call_deferred + cancellation), CLI validator writing `validation` blocks, CI integration (DEC-009), nightly job.
- Requirements: FR-036, FR-037, FR-038, FR-039, SYS-003..005, NFR-010, NFR-017.
- Prerequisites: P2 approval; DEC-003/004/012 approval.
- Tasks: TASK-037..050. Files: `src/core/solver.gd`, `tests/solver_test.gd`, CI workflow updates.
- Tests: T17–T20 pass; 1000 random boards fuzz: no crash, budget respected (T38); T39/T40.
- Exit criteria per GDD M3.
- Approval gate: P4 start.

### Phase 4 — MVP Level Content (M4)

- Objective: 30 validated handcrafted levels (Worlds 1–2).
- Scope: level authoring per GDD §4.2 bands (W1: 3×3–4×4, DS 5–20; W2: 4×4, DS 20–35), world files (DEC-002 root), strict schema cleanups, solvability + gate verification through the pipeline, DS banding, teaching-level branching ≥2, playtest protocol (5 external playtests).
- Requirements: FR-040, DATA-002/003, G-2.
- Prerequisites: P3 approval; DEC-002 approval.
- Tasks: TASK-051..060. Files: `data/levels/w1.json`, `w2.json`, validator reports.
- Tests: all GDD §4.5 gates green per level; T20.
- Exit criteria: all gates pass; 90% W1 clear rate in 5 playtests (GDD M4).
- Risks: difficulty banding iterations → validator feedback loop is fast by design.
- Approval gate: content freeze for MVP; P5/P6 continue.

### Phase 5 — Gameplay Interface (M5)

- Objective: full playable loop, on-device.
- Scope: BoardView/BirdView, InputHandler (tap disambiguation, lock window), HUD, AnimationCoordinator + RotationController (escape → wave → settle; stagger cap DEC-006), blocked feedback, win/deadlock screens, pause overlay, coach marks, board auto-scale + safe areas (DEC-010).
- Requirements: FR-017 (gameplay subset), FR-018, FR-021, FR-022, FR-030 (blocked haptics), FR-032..FR-035, UI-001..010.
- Prerequisites: P2 approval; DEC-006/010 approval.
- Tasks: TASK-061..078. Files: `src/gameplay/*`, `src/ui/screens/gameplay.tscn` + overlays.
- Tests: T23, T26 (gameplay subset), T27–T28, T34, T41.
- Exit criteria: full loop playable end-to-end; ≤550 ms resolution window on device (GDD M5).
- Approval gate: P6/P7 start.

### Phase 6 — Menus and Persistence (M6)

- Objective: meta UI + trustworthy saves.
- Scope: splash, main menu, level select (unlock states), settings screen, ScreenManager (stack, transitions, back gestures), SaveManager (atomic writes, v3 baseline, migrator framework + synthetic fixtures per DEC-005, recovery ladder), autosave triggers, reset progress.
- Requirements: FR-014, FR-015, FR-019, FR-023..FR-027, FR-017 (full set), SYS-006/007.
- Prerequisites: P5 approval; DEC-005 approval.
- Tasks: TASK-079..092. Files: `src/ui/screens/*`, `src/core/save_manager.gd`, `tests/save_test.gd`.
- Tests: T21, T24, T25, T42, T43; T26 (full matrix).
- Exit criteria: T21 passes; progress persists across reinstalls locally (GDD M6).
- Approval gate: P7 start.

### Phase 7 — Art, Audio, Accessibility, and Polish (M7) — MVP GATE

- Objective: production presentation; every §7/§8/§15 spec implemented.
- Scope: final asset integration per [ASSET_MANIFEST.md](ASSET_MANIFEST.md) (MVP set), full animation inventory (GDD §8.1), audio buses + ducking + all SFX/music, haptics patterns, reduced motion, high-contrast palette, glyph overlay, responsive/safe-area verification, performance optimization (atlas, pools, no per-frame allocs).
- Requirements: FR-028..FR-034, FR-031, NFR-001..009, NFR-013..014.
- Prerequisites: P5 + P6 approval.
- Tasks: TASK-093..112. Files: `assets/*` integration, animation/audio/a11y modules.
- Tests: T22, T29, T36, T37; device fps checks.
- Exit criteria: T22 passes; 60 fps on mid-tier; reduced motion verified — **MVP acceptance per [PRD.md](PRD.md) §11/§24** (GDD M7).
- Approval gate: MVP gate review → P8 start.

### Phase 8 — MVP Verification (M8)

- Objective: hardening; beta-quality evidence.
- Scope: QA cycle on the full device matrix, crash/ANR fixes, edge matrix (GDD §16.4) executed and documented, beta build distribution, store asset production (icons, screenshots in launch languages), F2P-compliance review (n/a surfaces in MVP — verify flags), performance re-verification.
- Requirements: all MVP FR/NFR; release gates 1–3 of [TEST_PLAN.md](TEST_PLAN.md) §23.
- Prerequisites: P7 + P4 approval.
- Tasks: TASK-113..126. Files: fixes across the tree; store kit.
- Tests: full suite + T30–T33 + manual matrix logs.
- Exit criteria: crash-free ≥99.5% beta; all GDD §16.6 criteria except store approval.
- Approval gate: release readiness review → P9.

### Phase 9 — Release Preparation (M9)

- Objective: store approvals + launch.
- Scope: closed beta (100 players), store listings, submission (Play + App Store), phased rollout, launch monitoring setup, 72 h post-launch watch.
- Requirements: FR-042/043 final; release gates 4–5.
- Prerequisites: P8 approval; store accounts; macOS CI for iOS build verification.
- Tasks: TASK-127..136.
- Exit criteria: approved on both stores; dashboards live; 72 h watch complete (GDD M9).
- Approval gate: launch; v1.1 planning begins with a fresh approval cycle.

## 7. Milestones

Milestone = phase exit review with recorded evidence: M0 bootable builds · M1 T01–T05 · M2 T06–T16 · M3 solver + fuzz · M4 30 gated levels + playtests · M5 playable loop ≤550 ms · M6 persistence proof · M7 MVP gate (18.1 criteria + T22) · M8 beta evidence · M9 store launch. GDD §17 exit criteria are the normative definitions; this roadmap adds the approval-gate wrapper.

## 8. Deliverables

Per phase: code + tests (headless green), docs updated same-PR, checklist statuses with verification notes, development-log entries, CI evidence links. Product-level: P4 → validated level files; P7 → integrated asset set; P8 → store kit + beta; P9 → live store builds + monitoring.

## 9. Exit Criteria

Normative per GDD §17 table (reproduced in §4 above). Two cross-cutting rules: (1) no phase closes with a failing test in its scope; (2) no `[PROPOSED]` DEC touching a shipped feature may remain unapproved at phase close — it must be approved or the feature reverted.

## 10. Risks

| Risk | Phase | Mitigation |
|---|---|---|
| iOS provisioning/macOS CI | P0, P8–P9 | Start paperwork at P0; macOS runner decision recorded then |
| Solver budget overruns on authored boards | P4 | Reduce bird count / widen branching (GDD §5.4 policy) |
| Animation window regression (CR-002) | P5 | DEC-006 cap + T22 on-device assert |
| Save corruption edge cases | P6 | Synthetic fixtures + T42/T43 atomicity/ladder tests |
| Asset pipeline slip | P7 | Placeholder policy keeps P5–P6 unblocked; MVP asset set is small |
| Playtest clear-rate miss | P4 | Validator branching metrics guide retuning before retest |
| Scope creep into Post-MVP | all | [AGENTS.md](AGENTS.md) §16 prohibitions; phase approval gates |

## 11. Release Preparation

P8 produces the store kit (icons, screenshots, listing copy EN, data-safety forms, privacy policy, rating questionnaire); P9 runs submission + phased rollout + 72-hour monitoring (crashes, reviews, store vitals). Store metadata localized per launch markets where feasible (GDD §15.5); MVP ships EN UI.

## 12. Post-MVP Roadmap

| Release | Scope summary | Source |
|---|---|---|
| v1.1 (+4 wks) | Hint system (3 tiers) + token economy; achievements; Worlds 3–4 content; locked-bird code + content debut at L46 (DEC-007) | GDD §18.2 |
| v1.2 (+8 wks) | Rewarded ads + IAP + premium bundle; cosmetics; daily challenges + streaks + seeded generation; double birds, one-way tiles, obstacles; Worlds 5–6; analytics | GDD §18.2 |
| v1.3 (+12 wks) | Compass birds + dial UX; Worlds 7–8; 120-level catalog complete | GDD §18.2 |
| v1.4+ | Procedural generation beyond dailies; Zen endless, weekly gauntlet; deep links + solution sharing | GDD §18.2 |

Each Post-MVP release is its own approval-gated mini-roadmap planned when scheduled; none may pull scope into the MVP (GDD §18.3 rationale).
