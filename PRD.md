# Flip Flock — Product Requirements Document (PRD)

| Field | Value |
|---|---|
| Document | PRD.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue; items marked **[PROPOSED]** await approval (see §25) |
| Primary source | Flip Flock GDD v1.0 (repository: `scripts/gdd_parts/part1-5.md`; built PDF: `download/FlipFlock_GDD_v1.0_2026-12-12.pdf`) |
| Related | [TDD.md](TDD.md) · [FSD.md](FSD.md) · [DATA_DICTIONARY.md](DATA_DICTIONARY.md) · [TEST_PLAN.md](TEST_PLAN.md) · [roadmap.md](roadmap.md) |

Requirement keywords follow RFC 2119 (MUST / SHOULD / MAY). Requirement IDs (`FR-`, `NFR-`, `SYS-`) are stable and referenced by [FSD.md](FSD.md), [TEST_PLAN.md](TEST_PLAN.md), and [CHECKLIST.md](CHECKLIST.md). Every requirement cites its GDD section of origin.

## 1. Product Overview

Flip Flock ("Free one. Spin the rest.") is a level-based, single-player logic puzzle for Android and iOS. The player frees geometric birds from a grid: tap a bird and, if its straight path to the board edge is clear, it escapes — and every remaining bird in its row and column rotates 90° clockwise. Each rescue rewrites the board, so the puzzle is about freeing birds in the right *order*. The game is portrait-only, built in Godot 4.3 with GDScript, ships 30 handcrafted solver-verified levels in its MVP (Worlds 1–2 of a 120-level catalog), and is fully offline. All monetization (rewarded ads, cosmetics, one-time premium bundle) is Post-MVP per GDD §18.

## 2. Product Vision

One instantly learnable rule produces deep, chained decision-making, delivered in a calm pastel presentation with zero time pressure. Flip Flock aims to become the daily five-minute logic snack for casual puzzle players: a game where every failure is explainable, every move is undoable, and every published level is machine-proven solvable before a human ever sees it. The row-and-column rotation cascade is the product's identity — competitors move pieces; Flip Flock moves the *rules underneath* the pieces.

## 3. Problem Statement

Casual puzzle players who want pure, deterministic logic face two unsatisfying extremes: (a) luck-driven match/tile games where outcomes feel unearned, and (b) static-topology puzzles (sliding block, pipe, maze) whose boards never evolve mid-solve and which reward one discovered trick per level. Time-gated and lives-based systems further punish deliberate thinkers. Flip Flock fills the gap with a deterministic, timer-free, fully undoable puzzle whose topology transforms after every successful move, while guaranteeing fairness through a solver-validated level pipeline (GDD §5.5).

## 4. Product Goals

| ID | Goal | Measure |
|---|---|---|
| G-1 | Ship the MVP in ~16 weeks (GDD §17 M0–M9) | Store-approved builds on Android + iOS |
| G-2 | 100% of published levels are solver-proven solvable | CI gate green on every release tag (GDD §16.3) |
| G-3 | Teach the core loop without a text wall | 100% of playtesters clear L1 with ≤2 coach marks (GDD §1.6) |
| G-4 | Deliver a calm, accessible, offline-first experience | 0 time gates; 0 network calls in MVP; 15.1 checklist green |
| G-5 | Establish an extensible base for the 120-level catalog and fair monetization | Architecture isolates Post-MVP systems behind flags (GDD §12.3) |

## 5. Target Audience

Source: GDD §1.4.

| Segment | Description | Share |
|---|---|---|
| Core: casual puzzle players | Daily short sessions; logic without time pressure (Unblock Me, Rush Hour audiences) | 60% |
| Secondary: puzzle enthusiasts | Optimize, replay for ratings, engage with daily challenges | 25% |
| Tertiary: hyper-casual drifters | Arrive via store featuring; need instant onboarding | 15% |

Demographics: age 18–65, mobile-first, mixed gender with the typical puzzle-category female skew, global with launch emphasis on EN / ES / PT-BR / TR markets. Accessibility-first design is a business requirement, not a nicety (GDD §15).

## 6. Player Expectations

- Instant onboarding: first level playable within seconds of install (GDD §6.1–6.3).
- Short, self-contained sessions: 1–3 minutes per level; 5–15 minutes per session (GDD §1.1).
- No pressure systems: no timers, lives, energy, or forced fails (GDD §1.6 pillar "Calm, not rushed").
- Safety nets: unlimited free undo, free restart, and deadlock recovery that explains the cause (GDD §3.8, §6.9).
- Determinism: identical inputs produce identical outcomes; zero randomness inside levels (GDD §1.5).
- Replayability: cleared levels replayable anytime with persistent best stars/time (GDD §9.8).
- Offline play: full game usable in airplane mode (GDD §12.7).

## 7. Core Value Proposition

The **row-and-column rotation cascade** is the USP: one escape visibly reconfigures the entire board's possibilities, and the player can always see the whole consequence chain before committing. Differentiation (GDD §1.5): sliding-block puzzles have static orientations; match-3 leans on luck; pipe/maze puzzles have static topology. Flip Flock's topology mutates after every successful escape while remaining 100% deterministic and fully undoable — every published level is proven solvable by the same rules module that runs the game.

## 8. Product Design Principles

Source: GDD §1.6 (normative pillars, each with its measurable test).

| Pillar | In practice | Measurable test |
|---|---|---|
| One-rule clarity | New player finishes L1 without a text wall | 100% of playtesters clear L1 with ≤2 coach marks |
| Cascading consequence | Every escape changes at least one other bird when any remain | Validator: first move of every level triggers a wave touching ≥1 bird, unless ≤1 bird remains |
| Instant readability | Board state understood at a glance | Direction indicator recognized in <1 s in 5-second exposure tests |
| Fairness first | Every failure explainable; undo always available; every level solvable | 0 unrecoverable states; 100% levels solver-verified |
| Calm, not rushed | No timers, lives, energy, forced fails | 0 time gates anywhere in level or meta systems |

## 9. Platforms and Distribution

| Item | Decision | Source |
|---|---|---|
| Platforms | Android 8.0+ (API 26+); iOS 14+ | GDD §1.1 |
| Orientation | Portrait only, locked | GDD §1.1, §12.2 |
| Distribution | Google Play; Apple App Store | GDD §17 M9 |
| Price | Free-to-play | GDD §1.1 |
| Business model | Rewarded ads + cosmetics + one-time premium unlock — all Post-MVP (v1.2+) | GDD §11, §18 |
| Content rating | E (Everyone) / 4+ | GDD §16.6 |
| Engine | Godot 4.3+, GDScript (see TDD) | GDD §12.1 |

## 10. Product Scope

**In scope (MVP, v1.0):** core grid gameplay with standard birds and four directions; row+column rotation waves; blocked-move feedback; win and deadlock detection; undo and restart; solver + level validation pipeline; 30 handcrafted levels (Worlds 1–2); screens 6.1–6.9; local save (schema v3) with recovery; core animations and audio; accessibility features per §17 below; Android + iOS builds.

**Out of scope (MVP):** every Post-MVP item in §12 below. Nothing gameplay-advantageous is purchasable at any point in the product's life (GDD §11.1).

## 11. MVP Definition

Source: GDD §18.1 (authoritative MVP feature set with acceptance criteria).

| MVP feature | Acceptance criteria | FR refs |
|---|---|---|
| Core grid gameplay, standard birds, four directions | R1–R10 implemented in GridModel only; T01–T10 pass | FR-001..FR-007, FR-044 |
| Row + column rotation waves | T06–T08 pass; wave payload drives animation (GDD §12.3) | FR-006 |
| Basic animations | Escape, wave, shake, win sequences; ≤550 ms resolution window; reduced-motion honored | FR-035, FR-031 |
| Level completion + stars (v1.0 rules) | Every completion records 3 stars; win flow complete | FR-016, FR-020 |
| Restart + undo | GDD §3.9 contract exact; T13–T14 pass | FR-010, FR-011, FR-045 |
| ≥30 handcrafted levels (Worlds 1–2) | All GDD §4.5 gates pass; W1 playtest clear rate 90% | FR-040 |
| Basic UI | Screens 6.1–6.9 only; navigation complete; no dead screens | FR-017, UI-002 |
| Local progress saving | v3 schema, atomic writes, recovery ladder; T21 passes | FR-023..FR-027 |

## 12. Explicit MVP Exclusions

The following MUST NOT ship in v1.0 (GDD §18.2–18.3). Non-standard entity *rules* may be merged into `GridModel` early behind feature flags, but their content MUST NOT debut before its scheduled release.

| Exclusion | Target release | Source |
|---|---|---|
| Hint system (3 tiers) + token economy | v1.1 | GDD §10, §18.2 |
| Achievements | v1.1 | GDD §9.3 |
| Worlds 3–4 content; locked-bird content debut (subject to CR-001) | v1.1 | GDD §18.2 + clarification |
| Double birds, one-way tiles, obstacles + Worlds 5–6 | v1.2 | GDD §18.2 |
| Rewarded ads, IAP, premium bundle, cosmetics | v1.2 | GDD §11 |
| Daily challenges, streaks, seeded generation | v1.2 | GDD §9.4, §5.6 |
| Compass birds + Worlds 7–8 (120-level catalog) | v1.3 | GDD §18.2 |
| Replay-code import, deep links, Zen endless, weekly gauntlet | v1.4+ | GDD §9.8, §18.2 |
| Leaderboards | Out of scope entirely (solution sharing covers the social loop) | GDD §18.3 |
| Analytics / crash reporting | v1.2 (opt-in, PII-free) | GDD §12.7 |
| Share-card export | **[PROPOSED]** defer to v1.1 — see CR-007 | GDD §9.8 vs §6.8 |

## 13. Post-MVP Roadmap Overview

| Release | Content summary | Source |
|---|---|---|
| v1.1 (+4 wks) | Hints (3 tiers), token economy, achievements, Worlds 3–4 with locked birds debuting at L46 (per GDD §18.2 clarification — see CR-001) | GDD §18.2 |
| v1.2 (+8 wks) | Ads + IAP + cosmetics, daily challenges, double birds, one-way tiles, obstacles, Worlds 5–6, analytics | GDD §18.2 |
| v1.3 (+12 wks) | Compass birds, Worlds 7–8, 120-level catalog complete | GDD §18.2 |
| v1.4+ | Procedural generation beyond dailies, extra modes, deep links + solution sharing | GDD §18.2 |

Sequencing rationale (GDD §18.3): monetization waits for retention surfaces; hints wait for a solver-proven catalog; compass birds wait for a validated input-model change. Detailed phase plan: [roadmap.md](roadmap.md).

## 14. User Journeys

### 14.1 New player — first session (target < 2 minutes to first clear)

1. App opens → Splash (1200 ms) → Main Menu; profile auto-created in local save (FR-023).
2. Tap **Play** → loads level 1 directly (GDD §6.3) → board fades in, HUD shows "Rescued 0 / N" (FR-012).
3. Coach mark (L1–L3 only) explains tap-to-fly (FR-022); player taps a bird with a clear path → escape + row/column rotation wave (FR-004..FR-006).
4. A blocked tap shakes with thud + light haptic and changes nothing (FR-007) — the player learns failure is inert.
5. Final escape → win flock animation → Level Complete screen: 3 stars (MVP rule), Next loads the next level in <100 ms (FR-020).

### 14.2 Returning player — daily session

1. Launch → Main Menu → **Continue** (Level Select jumps to next uncleared level) (FR-014, FR-015).
2. Plays several levels; progress, best stars, and best times persist via atomic autosave (FR-023, FR-026).
3. Quitting mid-level intentionally does not persist the in-progress board; the level restarts from its initial state next time (FR-027) — matches undo-stack semantics (GDD §14.1).

### 14.3 Stuck player — deadlock recovery

1. Player escapes into a position where no bird has a clear path → Deadlock screen appears after the wave settles (FR-009, FR-021).
2. Screen explains the cause ("No bird has a clear path") and offers Undo (primary), Restart, Map — all free (FR-010, FR-011).
3. Undo restores the byte-exact previous snapshot in <16 ms with a 120 ms crossfade; the player re-plans and clears the level. Stars are unaffected by undo/restart (FR-016).

## 15. Functional Requirements

Priorities: **M** = Must (MVP), **S** = Should, **C** = Could (Post-MVP). Scope: MVP or Post-MVP. Acceptance shorthand references GDD test IDs; full criteria in §24.

### 15.1 Gameplay core

| ID | Requirement | Pri | Scope | Source | Depends | Acceptance |
|---|---|---|---|---|---|---|
| FR-001 | Board is a rows×cols grid; cells addressed (row,col) 0-based; boundary-facing birds have trivially clear paths | M | MVP | GDD §3.1 | — | T01 |
| FR-002 | Standard bird entities occupy distinct cells with direction U/R/D/L (0–3) | M | MVP | GDD §3.1–3.2 | FR-001 | T01 |
| FR-003 | Tapping a living bird triggers an escape attempt in its facing direction | M | MVP | GDD §3.3 R2, §3.6 | FR-002 | T02 |
| FR-004 | Path validation: flight valid iff every cell strictly after the bird to the edge is free of birds and solid obstacles | M | MVP | GDD §3.3 R3, §3.5 | FR-001 | T02–T04 |
| FR-005 | Successful escape removes the bird, increments moves by exactly 1, removal before rotation | M | MVP | GDD §3.3 R5, §3.6 | FR-004 | T05 |
| FR-006 | Rotation wave: all living birds sharing the escapee's row or column rotate +1 CW simultaneously; escapee excluded; sets disjoint | M | MVP | GDD §3.3 R6, §3.4, §3.6 | FR-005 | T06–T08 |
| FR-007 | Blocked attempt is inert: no rotation/removal/move increment; outputs shake (150 ms), blocked SFX, light haptic only | M | MVP | GDD §3.3 R4, §3.8 | FR-004 | T03, T14 |
| FR-008 | Win when living count reaches 0; final empty wave is a legal no-op | M | MVP | GDD §3.3 R8 | FR-005 | T15 |
| FR-009 | Deadlock when board non-empty and no living bird has a valid escape; evaluated only after each escape resolves | M | MVP | GDD §3.3 R9 | FR-004, FR-008 | T16 |
| FR-010 | Undo restores exact previous snapshot (living set, directions, types, move counter); unlimited, free, <16 ms; blocked taps push nothing | M | MVP | GDD §3.9, §10.3 | FR-005 | T13–T14 |
| FR-011 | Restart restores initial level state; clears undo stack; confirmation only when ≥1 move made | M | MVP | GDD §3.9, §10.4 | FR-010 | T14, AC-R |
| FR-012 | HUD shows "Rescued X / N"; moves = successful escapes only | M | MVP | GDD §3.9 | FR-005 | T01 |
| FR-044 | Canonical state key per GDD §5.2; identical state ⇒ identical behavior in game, solver, tests | M | MVP | GDD §5.2 | FR-006 | T13, T19 |
| FR-045 | Restart confirmation modal only after ≥1 move; absent at 0 moves | M | MVP | GDD §3.9 | FR-011 | AC-R |

### 15.2 Progression, levels, and UI

| ID | Requirement | Pri | Scope | Source | Depends | Acceptance |
|---|---|---|---|---|---|---|
| FR-013 | Levels load from JSON, strict-mode schema validation (unknown fields = errors), <100 ms | M | MVP | GDD §13.1, §5.5 | — | T01, LV gate |
| FR-014 | Level n+1 unlocks on clearing level n; world w on clearing all 15 of w−1; no other gates | M | MVP | GDD §9.1 | FR-016 | AC-U |
| FR-015 | Level Select: world tabs, 5×3 node grid, Continue button, locked/cleared/current node states | M | MVP | GDD §6.4 | FR-014 | AC-U |
| FR-016 | MVP star rule: every completion records 3 stars; never reduced later; best-stars persist | M | MVP | GDD §4.4 note, §18.1 | FR-008 | AC-S |
| FR-017 | Screens 6.1–6.9 implemented per GDD §6; ≤3 taps between any screens; back gesture pops one level | M | MVP | GDD §6.0 | — | T26 |
| FR-018 | Pause overlay auto-opens on focus loss; Resume/Restart/Settings/Quit to Map | M | MVP | GDD §6.6 | FR-017 | AC-P |
| FR-019 | Settings: Music, SFX, Haptics, Reduced Motion, Direction Glyphs, High-Contrast, Reset Progress (double confirm + 2 s hold); all apply instantly and autosave | M | MVP | GDD §6.7, §15.1 | FR-023 | T24, AC-SET |
| FR-020 | Level Complete screen: stars pop, rescued count, best time, Replay/Map/Next; Next loads next level <100 ms | M | MVP | GDD §6.8 | FR-008 | AC-W |
| FR-021 | Deadlock screen: cause line + Undo (primary), Restart, Map; never punitive | M | MVP | GDD §6.9 | FR-009 | AC-D |
| FR-022 | Coach marks only in L1–L3 and mechanic debuts; one line + pointing hand; dismissed by any tap | M | MVP | GDD §6.5, §4.3 | FR-017 | AC-C |
| FR-035 | Resolution window (tap→input unlock) ≤550 ms; input locked during resolution; taps dropped, not queued | M | MVP | GDD §8.2, §3.4 | FR-005 | T22, AC-AN |

### 15.3 Save and persistence

| ID | Requirement | Pri | Scope | Source | Depends | Acceptance |
|---|---|---|---|---|---|---|
| FR-023 | Local save schema v3; atomic write (tmp + rename), previous good copy retained as `.bak` | M | MVP | GDD §14.1–14.2 | — | T21, T42 |
| FR-024 | Load applies forward-only migrations; future-version saves preserve known fields, default unknowns, warn | M | MVP | GDD §14.2 | FR-023 | T21, T25 |
| FR-025 | Recovery ladder: parse save → parse bak → defaults + purchase restore; corrupt file kept as `save.corrupt`; honest toast | M | MVP | GDD §14.2 | FR-023 | T21 |
| FR-026 | Autosave on: level complete, settings change, inventory change, app pause | M | MVP | GDD §14.2 | FR-023 | T24 |
| FR-027 | In-progress boards are NOT saved on quit; levels restart from initial state | M | MVP | GDD §14.1 | — | AC-SV |

### 15.4 Audio, haptics, and accessibility

| ID | Requirement | Pri | Scope | Source | Depends | Acceptance |
|---|---|---|---|---|---|---|
| FR-028 | All 10 SFX (GDD §8.3) integrated at correct triggers; every audio cue has a visual twin | M | MVP | GDD §8.3 | — | AC-AU |
| FR-029 | Music: menu + gameplay loops, win sting; melody layer ducks −6 dB during resolution windows | M | MVP | GDD §8.4 | FR-028 | AC-AU |
| FR-030 | Haptics: escape light, blocked medium, stars pattern; single master toggle | M | MVP | GDD §3.8, §15.1 | — | AC-AU |
| FR-031 | Reduced Motion: halves durations, disables shake/particles/stagger/overshoot; logic timing unchanged | M | MVP | GDD §15.3, §8.2 | FR-035 | T28 |
| FR-032 | Direction Glyphs toggle draws a bold arrow overlay on every bird, legible at minimum cell size | M | MVP | GDD §15.1 | FR-002 | T27 |
| FR-033 | High-Contrast palette: WCAG-AA pairs; text ≥4.5:1, objects ≥3:1 | M | MVP | GDD §15.1 | — | T29 |
| FR-034 | Touch targets ≥48 dp; board cells ≥44 dp on smallest supported device | M | MVP | GDD §15.1 | — | T37 |

### 15.5 Solver and level validation (development tooling shipped with the pipeline)

| ID | Requirement | Pri | Scope | Source | Depends | Acceptance |
|---|---|---|---|---|---|---|
| FR-036 | `CAN_SOLVE` memoized DFS reusing GridModel rules; budgets 2 s (in-game), 10 s (validation), 60 s (nightly); timeout never published as unsolvable | M | MVP (tooling) | GDD §5.3–5.4 | FR-044 | T17–T19, T38–T40 |
| FR-037 | `ANALYZE` computes solvable, firstMoveBranching, forcedDepth, uniqueOrder, DS | M | MVP (tooling) | GDD §4.1, §5.3 | FR-036 | T20 |
| FR-038 | Validation pipeline: schema → rules sanity → solve → metrics → gates; all GDD §4.5 criteria enforced on every PR touching core or levels | M | MVP (tooling) | GDD §5.5, §16.3 | FR-036, FR-037 | T20, CI gate |
| FR-039 | Nightly full-catalog re-validation, 60 s/level cap | M | MVP (tooling) | GDD §5.5 | FR-038 | CI gate |
| FR-040 | 30 MVP levels (Worlds 1–2) authored and validated; teaching levels have firstMoveBranching ≥2; no initially deadlocked levels | M | MVP | GDD §4.2, §4.5, M4 | FR-038 | LV gate, AC-L |

### 15.6 Platform

| ID | Requirement | Pri | Scope | Source | Depends | Acceptance |
|---|---|---|---|---|---|---|
| FR-041 | MVP ships with zero network calls; fully offline | M | MVP | GDD §12.7 | — | AC-OFF |
| FR-042 | Android build (AAB) installs and boots on API 26+ devices | M | MVP | GDD §1.1, M0 | — | Device matrix |
| FR-043 | iOS build installs and boots on iOS 14+ devices | M | MVP | GDD §1.1, M0 | — | Device matrix |

### 15.7 Post-MVP functional requirements (reference only — not MVP scope)

FR-101 locked birds (v1.1, R7) · FR-102 double birds (v1.2, R7) · FR-103 one-way tiles (v1.2, R3) · FR-104 solid obstacles (v1.2, R3) · FR-105 compass birds + dial (v1.3, R2 exception) · FR-106 3-tier hints (v1.1, GDD §10.1) · FR-107 hint token economy (v1.1, §9.5) · FR-108 achievements (v1.1, §9.3) · FR-109 daily challenges + streaks (v1.2, §9.4) · FR-110 rewarded ads (v1.2, §11.2) · FR-111 IAP + premium bundle (v1.2, §11.3) · FR-112 cosmetics (v1.2, §9.6) · FR-113 Worlds 3–8 content (v1.1–v1.3) · FR-114 replay-code import + deep links (v1.4+, §9.8). Behavior specs: [FSD.md](FSD.md) Post-MVP annex; data: [DATA_DICTIONARY.md](DATA_DICTIONARY.md).

## 16. Non-Functional Requirements

Authoritative targets from GDD §14.3 (measurement method per GDD §16.2 T22 and §16.5 device matrix). These are product commitments, not aspirations.

| ID | Requirement | Target | Source | Measured by |
|---|---|---|---|---|
| NFR-001 | Frame rate | 60 fps target / 30 fps floor (low-end), 60 sustained (iPhone 12+) | GDD §1.1, §14.3 | T22 profiler gate; device matrix |
| NFR-002 | Cold start to menu | ≤3.0 s low-end Android (2 GB Go class) / ≤1.5 s iPhone 12+ | GDD §14.3 | T30 |
| NFR-003 | Level load | ≤100 ms low-end / ≤60 ms modern | GDD §14.3, §2.1 | T01 timing assert |
| NFR-004 | Grid logic op (validation + wave) | ≤0.5 ms low-end / ≤0.3 ms modern | GDD §14.3 | T22 |
| NFR-005 | Memory | ≤180 MB low-end / ≤300 MB modern | GDD §14.3 | T32 |
| NFR-006 | Install size | ≤60 MB both platforms | GDD §14.3 | T31 |
| NFR-007 | Battery (30 min play) | <8% low-end / <6% modern | GDD §14.3 | Manual device log |
| NFR-008 | Resolution window | ≤550 ms tap→unlock, on-device | GDD §8.2 | T22 |
| NFR-009 | Undo latency | <16 ms, instant | GDD §3.9 | T13 |
| NFR-010 | Solver budgets | 2 s in-game / 10 s validation / 60 s nightly; timeout ≠ unsolvable | GDD §5.4 | T38–T40 |
| NFR-011 | Stability | Crash-free sessions ≥99.5% beta; Android ANR <0.47% | GDD §16.6 | Beta telemetry |
| NFR-012 | Offline | Zero network calls in MVP; airplane mode fully playable | GDD §12.7 | AC-OFF |
| NFR-013 | Contrast | Text ≥4.5:1, game objects ≥3:1 (WCAG AA) | GDD §7.2, §15.1 | T29 contrast script |
| NFR-014 | Allocation discipline | Zero per-frame allocations in GridModel; FX pool fixed 128 | GDD §14.4 | T22 |
| NFR-015 | Save I/O | <20 KB per save; synchronous-safe writes <10 ms | GDD §14.2 | T21, T42 |
| NFR-016 | Localization readiness | 100% key-based strings via `tr()`; no concatenation; pseudo-loc QA pass | GDD §15.5 | T26 + pseudo-loc run |
| NFR-017 | Determinism | Same state key ⇒ same behavior across game, solver, tests | GDD §19.1 | T19 |
| NFR-018 | Compatibility | Android 8.0+ (API 26+); iOS 14+; aspects 16:9–21:9 + 4:3 tablets (letterboxed) | GDD §1.1, §16.5 | T33, T37 |

## 17. Accessibility Requirements

Source: GDD §15.1 (normative). All are MVP.

| Feature | Default | Requirement | FR/NFR |
|---|---|---|---|
| Direction glyphs overlay | off | Bold Charcoal arrow, 70% opacity, on every bird; legible at minimum cell size | FR-032 |
| High-contrast palette | off | WCAG-AA pairs swap; text ≥4.5:1, objects ≥3:1 | FR-033, NFR-013 |
| Color independence | always on | No mechanic is color-only; every state has a shape twin (beak/eye, padlock, chevrons, dial, wind chevron) | NFR-013 |
| Reduced motion | auto (OS) | Halve durations; disable shake, particles, stagger, overshoot; logic timing unchanged | FR-031 |
| Haptics | on | Escape light, blocked medium, stars pattern; single master toggle | FR-030 |
| Touch targets | — | ≥48 dp; board cells ≥44 dp on smallest device | FR-034 |
| Typography | — | Nunito + Noto fallback; body ≥14 pt equivalent; UI scale 100/115% | NFR-016 |
| Audio independence | always on | Every audio cue has a visual twin; fully playable muted | FR-028 |
| One-handed reach | — | Primary actions in bottom 60% of screen | UI-002 |

Color-blind support (GDD §15.2): direction/mechanic states never rely on hue; palette validated against deuteranopia/protanopia simulations; Tier-2 hint text names the edge rather than pointing with color.

## 18. Performance Requirements

The GDD §14.3 table is the authoritative target set — reproduced in §16 above — and is enforced, not aspirational: frame-budget rule "logic + view together <8 ms at 60 fps on the low-end device" is tested by profiler gate T22 (GDD §16.2). Verification methods and device matrix are defined in [TEST_PLAN.md](TEST_PLAN.md); no performance claim may be made without test evidence on the [16.5] device matrix.

## 19. Offline Behavior

The MVP performs zero network calls (GDD §12.7). All levels, saves, and settings are local. Airplane mode changes nothing about gameplay; the only future network-dependent surfaces (ad offers, store) hide themselves gracefully when unavailable (GDD §6.0, §11.4 rule 5). No cloud save, no account, no online features at v1.0.

## 20. Privacy Requirements

- MVP: no analytics, no crash reporting, no ad SDKs, no accounts, no PII. Saves live in `user://` only (GDD §12.7).
- v1.2 (Post-MVP): analytics are opt-in, batched, PII-free (event list in GDD §12.7); crash reporting joins analytics, never before.
- Privacy policy and store data-safety forms reflect this minimal posture (GDD §16.6). Content rating E / 4+.

## 21. Progression and Retention Requirements

- Sequential unlocks only: level n+1 after level n; world w after all 15 of w−1 (GDD §9.1). No keys, lives, energy, or wait gates.
- Stars measure self-reliance (hints used), not speed or moves; MVP records 3 stars per completion, never reduced later (GDD §4.4).
- Replayability: cleared levels replayable; best stars and best time persist (GDD §9.8).
- Retention surfaces are deliberately Post-MVP: achievements (v1.1), dailies + streaks with a no-guilt grace freeze (v1.2), cosmetics (v1.2) (GDD §9.3–9.6). None may gate level access or alter solvability.
- Solution sharing covers the social loop without leaderboards and their moderation cost (GDD §18.3).

## 22. Success Metrics

MVP success = the release acceptance criteria of GDD §16.6: all T01–T22 green, 100% levels pass CI gates, crash-free ≥99.5% beta, ANR <0.47%, performance met on device matrix, accessibility checklist pass, store packages complete. Product KPIs (Post-MVP analytics, opt-in): W1 completion ≥90% in playtests, sessions 5–15 minutes, D1/D7 retention (targets **[PROPOSED]** — pending launch data), 3-star rate on new levels (funnel health). Because the MVP has no analytics, pre-launch measurement is via structured playtests (GDD M4: 5 external playtests, 90% W1 clear rate).

## 23. Risks and Dependencies

| Risk | Impact | Mitigation | Source |
|---|---|---|---|
| Solo-developer bandwidth; single point of failure | Schedule slip | Serial roadmap front-loads playable core (M1–M2); AI-agent workflow with approval gates ([AGENTS.md](AGENTS.md)) | GDD §17 |
| Level authoring bottleneck (120 handcrafted levels) | Content starvation | Solver-first pipeline (M3 before content M4); procedural generation Post-MVP; validator gives instant feedback | GDD §5, §5.6 |
| Godot iOS export/plugin maturity (ads, billing) | v1.2 slip | Monetization deliberately deferred; plugin re-evaluation at build time | GDD §12.1, §12.7 |
| Scope creep from advanced mechanics | MVP dilution | Feature flags; Post-MVP features MUST NOT ship early (GDD §18.2); CR register discipline | GDD §18 |
| Asset pipeline licensing | Store rejection / takedown | CC0-or-owned policy; contrast check at import ([ASSET_MANIFEST.md](ASSET_MANIFEST.md)) | GDD §7.7 |
| Store compliance (F2P, data-safety, rating) | Submission rejection | Compliance review in M8; E/4+; no loot boxes, no gacha (GDD §11.5) | GDD §16.6 |
| Ambiguity in GDD (see conflict register) | Agent invents behavior | All open items logged as CR-xxx with proposed resolutions, approval required ([TDD.md](TDD.md) §38) | Master prompt §5 |

## 24. Acceptance Criteria (MVP Features)

Testable Given/When/Then for every MVP feature (GDD §18.1). "Dev" references are module names; test IDs in [TEST_PLAN.md](TEST_PLAN.md).

```text
Feature: Core grid gameplay (FR-001..FR-005)
Given a valid level JSON loaded into GridModel
When the player taps a bird whose path to the edge is clear
Then the bird is removed from the board, moves increments by exactly 1,
And removal happens before any rotation, and no other state changes.

Feature: Rotation wave (FR-006)
Given a successful escape at cell (r,c)
When the rotation wave executes
Then every living bird with row==r or col==c rotates +1 CW exactly once,
And no other bird changes direction, and the escaped bird is not rotated.

Feature: Blocked attempt (FR-007)
Given a bird whose path contains a blocker at cell B
When the player taps it
Then shake(150ms)+sfx_blocked+light haptic play, no state or move counter changes,
And BLOCKED_AT equals B (drives shake direction).

Feature: Win (FR-008)
Given a board with exactly one living bird
When it escapes
Then board_cleared fires, the empty rotation wave is a no-op, and no crash occurs.

Feature: Deadlock (FR-009, FR-021)
Given a non-empty board where no living bird has a valid escape
When the current escape resolves
Then deadlock_reached fires and the Deadlock screen offers Undo/Restart/Map,
And deadlock is never evaluated mid-animation.

Feature: Undo (FR-010) [AC-U core]
Given at least one successful escape this attempt
When the player activates Undo
Then the exact previous snapshot is restored (living set, directions, types, moves),
Undo completes in <16 ms, and the undo stack is popped exactly once.
Given an empty undo stack or a blocked tap having just occurred
When Undo is pressed
Then the button is disabled / nothing is pushed respectively.

Feature: Restart (FR-011, FR-045) [AC-R]
Given at least one move made
When the player activates Restart
Then a confirmation modal appears, and on confirm the initial state is restored
And the undo stack is cleared.
Given zero moves made
When Restart is activated
Then no confirmation is shown.

Feature: Stars, MVP rule (FR-016) [AC-S]
Given any level completion in v1.0
When the Level Complete screen appears
Then 3 stars are recorded, and the best-stars store can only improve.

Feature: Level progression (FR-014, FR-015) [AC-U]
Given level n cleared
When the player returns to Level Select
Then level n+1 is unlocked and the node grid reflects cleared/current/locked states.

Feature: Save and restore (FR-023..FR-027) [AC-SV]
Given progress saved (schema v3)
When the app is killed and relaunched
Then progress, stars, settings, and stats are identical after load.
Given a corrupted save.json
When load runs
Then save.bak is tried, then defaults + recovery toast, and save.corrupt is retained.

Feature: Animations and resolution window (FR-035) [AC-AN]
Given any successful escape
When the escape resolves
Then input unlocks within 550 ms on-device, taps during the window are dropped,
And reduced-motion variants honor FR-031 with identical logic timing.

Feature: Coach marks (FR-022) [AC-C]
Given level 1 on first launch
When the board appears
Then at most 2 coach marks appear, one line each, dismissed by any tap.

Feature: Pause and settings (FR-018, FR-019) [AC-P, AC-SET]
Given gameplay
When the app loses focus
Then the Pause overlay opens automatically.
Given any settings toggle changed
When it changes
Then it applies instantly and autosaves within the current session.

Feature: Audio and haptics (FR-028..FR-030) [AC-AU]
Given any game event with a specified audio cue
When it triggers
Then the SFX plays and a visible twin exists, and the game is completable muted.

Feature: Offline (FR-041) [AC-OFF]
Given airplane mode enabled
When playing any MVP feature
Then behavior is identical to online play and no network call is attempted.

Feature: Level content (FR-040) [AC-L]
Given the 30 shipped MVP levels
When the CI validation pipeline runs
Then all GDD §4.5 gates pass and no level is initially deadlocked.
```

## 25. Open Product Decisions

The following are product-affecting conflicts from the specification audit. Full register with impact and resolutions: [TDD.md](TDD.md) §38. Each requires explicit designer approval before the affected phase starts; none may be resolved silently by an implementer.

| ID | Question | Proposed resolution | Approval |
|---|---|---|---|
| CR-001 | Locked-bird content debut: GDD §18.2 table says v1.2, its own clarification + §4.2 say v1.1 (L46) | Follow the clarification: v1.1 debut at L46; correct the table | Required |
| CR-002 | Ripple stagger (40 ms × Chebyshev) can exceed the 550 ms resolution window (GDD §8.1 vs §8.2) | Cap stagger so the wave fits the 250 ms budget (DEC-006) | Required |
| CR-007 | Share-card export listed as MVP-adjacent in §9.8 but absent from §6.8 screen spec and §18.1 MVP list | Defer share card to v1.1 (DEC-008) | Required |
| CR-010 | GDD §14.1 sample save contains internally inconsistent illustrative data | Editorial only: treat sample as illustrative; validator tests use synthetic fixtures | Not required (record) |
| CR-013 | GameController appears in the GDD §12.3 architecture diagram but not in the module table or folder structure | Add `src/gameplay/game_controller.gd` as gameplay FSM owner (DEC-013) | Required |

Non-blocking product notes: exact Godot version pin (CR-008/DEC-001), solver result contract (CR-003/DEC-003), DS formula clamping (CR-004/DEC-004), save migration baselines (CR-005/DEC-005), world JSON root (CR-006/DEC-002), safe-area handling (CR-009/DEC-010) — proposed and awaiting approval in [TDD.md](TDD.md) §38.
