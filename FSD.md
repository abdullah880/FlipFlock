# Flip Flock — Functional Specification Document (FSD)

| Field | Value |
|---|---|
| Document | FSD.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue; unresolved cases routed to [TDD.md](TDD.md) §38 |
| Primary source | GDD v1.0 §3 (rules), §6 (screens/UI), §8 (animation/audio), §10 (undo/restart), §14–15 (lifecycle/accessibility) |
| Related | [PRD.md](PRD.md) · [TDD.md](TDD.md) · [DATA_DICTIONARY.md](DATA_DICTIONARY.md) · [TEST_PLAN.md](TEST_PLAN.md) |

## 1. Document Purpose

Specify exactly how every Flip Flock feature behaves, from the player's perspective, at the level of screens, controls, state transitions, and edge cases. This document translates [PRD.md](PRD.md) requirements (FR-xxx) into concrete interaction rules; engineering contracts live in [TDD.md](TDD.md); data formats in [DATA_DICTIONARY.md](DATA_DICTIONARY.md).

## 2. Scope

MVP (v1.0): screens 6.1–6.9, standard birds only, 30 levels (Worlds 1–2), no hints/tokens/ads/IAP. Post-MVP behaviors are marked **(Post-MVP)** and specified only where the GDD defines them; they MUST NOT ship before their release version. All behaviors not defined here or in the GDD escalate per [AGENTS.md](AGENTS.md) — never invented silently.

## 3. Actors and User Roles

- **Player**: the only runtime actor. Touch input; no accounts, no profiles beyond the local single profile.
- **Designer/diagnostics** (dev builds only): receives logged state keys on impossible states (e.g., deadlock at move 0, GDD §6.9).
- **CI validator** (build-time actor, not a user): runs the level gates (GDD §5.5).

## 4. Global Gameplay Rules

Normative summary; full text is GDD §3 (authoritative) — engine contract in [TDD.md](TDD.md) §13–14.

- R1: one bird max per cell; obstacles fully occupy their cell. R2: tapping a bird commands an escape attempt in its facing direction (all-or-nothing). R3: flight valid iff every cell strictly after the bird, to the edge, is free of birds and solid obstacles (Post-MVP: one-way tiles block against their pass direction). R4: failed attempts change nothing — shake + sound + light haptic only, never counted as moves. R5: valid escape removes the bird, moves += 1, removal before rotation. R6: simultaneous row+column wave, +90° CW. R7 (Post-MVP): locked immune, double +180° once, compass never rotated. R8: win at living count 0; empty wave is a no-op. R9: deadlock = non-empty board with no valid escape, evaluated only after each escape resolves. R10: undo restores exact snapshots; restart restores initial state; both free; neither affects stars.
- Ambiguity rulings (GDD §3.4, final): escapee never rotated by its own wave; row/column wave sets are always disjoint (the shared cell was just vacated); defensive policy — a bird rotates at most once per wave; blocked taps rotate nothing; tiles/obstacles are immutable; multi-touch processes only the first contact; taps during the resolution window are dropped, not queued; undo cannot cross a restart; undo stack never runs out.

## 5. Application Startup

1. Cold launch → Splash (§6.1): cream background, centered logo mark flipping 90° every 400 ms (reduced motion: gentle scale pulse), studio credit, 1200 ms auto-advance; tap skips after 600 ms.
2. SaveManager loads profile (migrations + recovery ladder — §25); last-used profile auto-loads (GDD §2.1 step 1).
3. Destination: Main Menu, or Loading (§6.2) only if the next screen's prepare exceeds 400 ms (rare: first launch, cache clears).

## 6. Loading Behavior

Shown only for >400 ms prepares (levels load locally in <100 ms). Three bobbing birds + one rotating gameplay tip; no interactive elements; auto-advances when ready. Error state: asset integrity failure shows a Retry card; levels never require network (GDD §6.2).

## 7. Main Menu (Screen: MAIN_MENU)

- **Entry**: splash/transition or back from Settings. **Exit**: Play → Level Select; Settings; (Post-MVP) Daily/Cosmetics.
- Layout: animated logo top 20%; Play button (coral pill, center, gentle 2 s pulse, thumb zone); bottom row: Daily (Post-MVP), Cosmetics (Post-MVP), Settings (top-right icon); footer version number. Background: soft meadow with non-interactive birds (disabled under reduced motion).
- Fresh install: Play starts level 1 directly. Corrupted-save recovery toast surfaces here (GDD §6.3, §14.2).
- Acceptance: navigation to every reachable screen works; Play lands on Level Select (or level 1 on fresh install).

## 8. Level Selection (Screen: LEVEL_SELECT)

- World banner (name, progress x/15, star tally) + horizontal world tabs; 5×3 grid of level nodes per world; floating Continue button → next uncleared level.
- Node states: cleared (bird face + 3 mini-stars), current (coral ring pulse), locked (slate + padlock; tap → wiggle + "Clear the previous level"). Locked worlds: desaturated + padlock + "Clear World N-1"; cleared worlds show a laurel.
- Unlocking rule: sequential only (GDD §9.1); no other gates exist. Back gesture → Main Menu.
- Post-MVP: footer ad banner slot (never for premium owners).

## 9. Gameplay Screen (Screen: GAMEPLAY)

Zones (GDD §6.5): HUD bar (pause button 96 px left; center pill "Level w3_07" over "Rescued 3 / 8"; hint button 96 px right — hidden behind feature flag in MVP); board panel (cream rounded card, auto-scaled cells ≥44 dp); bottom bar (Undo left, Restart right, 96 px circles). Overlays: coach marks (L1–L3 + debuts), deadlock modal, win modal (Post-MVP: direction dial, hint tier sheet). Board dims 8% during the resolution window. Feedback: selection ring on touch-down; blocked shake per §16. Back gesture or pause opens the Pause overlay. Level JSON failure in shipped builds is impossible; the screen still renders a full-screen Retry card rather than crashing.

## 10. Board Interactions

Cells render from LevelData; birds from entity data with direction conveyed by beak/eye/wing geometry (GDD §7.3–7.4); optional glyph overlay (§29). Only living birds are interactive; empty cells, tiles, and obstacles are not. Board auto-scale: `cellSize = min(availWidth/cols, availHeight/rows)`, never below 44 dp.

## 11. Bird Selection and Input

Tap a living bird → selection ring (Mint, 2 px, 600 ms pulse loop) at touch-down; press scale 0.94 (80 ms in/out). Only the first touch within a resolution window is processed; concurrent contacts ignored (GDD §3.4). Tap vs swipe disambiguation: tap = release <200 ms and <12 px; swipes ≥24 px dominant-axis (dial use is Post-MVP). Tap targets ≥48 dp.

## 12. Tap and Swipe Interpretation

```text
ON_TAP(bird):
  if input locked during resolution: DROP (not queued)          [GDD 3.4]
  if bird is COMPASS (Post-MVP): show direction dial; await swipe/tap-arrow
  else: attempt escape in bird.dir (validation R3)
ON_SWIPE(bird, dir): Post-MVP compass only; validate like any escape; blocked choice shakes, changes nothing
```

## 13. Escape Validation

`IS_VALID_ESCAPE` (GDD §3.5): scan starts at the cell *after* the bird; a bird never blocks itself; every cell to the edge must be free of living birds and solid obstacles (Post-MVP: a one-way tile blocks iff its pass direction ≠ flight direction). Result: `CLEAR` or `BLOCKED_AT(r,c)` — the blocked cell drives the shake direction (recoil away from blocker) and Tier-2 hint text. Complexity O(rows+cols) — ≤7 checks on 8×8. A boundary-facing bird is trivially clear.

## 14. Successful Escape

1. Input locks. 2. Snapshot pushed (undo contract §19). 3. Bird removed; moves += 1. 4. Rotation wave computed and applied atomically (§15). 5. `bird_escaped` + `rotation_applied` fire; presentation plays escape animation: bird scales 1.05→0.9, alpha fade, translates along its flight path (280 ms, quad-in), trailing 8 feather sprites (24 px, gravity 200 px/s², 500 ms life) + `sfx_escape` + light haptic. 6. End conditions checked: win first, then deadlock (GDD §3.6). 7. Input unlocks at ≤550 ms total (§34 animation resolution).

## 15. Rotation Wave Behavior

Every living bird in the escapee's row rotates +90° CW; every living bird in its column rotates +90° CW; the wave is one atomic simultaneous transaction; the escapee is excluded (removed first); row and column sets are disjoint (GDD §3.4). Presentation: each affected bird spins 250 ms ease-out-back with 5° overshoot + Lavender arc flash; ripple stagger 40 ms × Chebyshev distance from the escape cell — **capped per DEC-006 [PROPOSED]** so the whole wave fits the 250 ms budget within the ≤550 ms window (see [TDD.md](TDD.md) §18). `sfx_rotate`: two-note pluck following wave size (1–3 voices). The `wave` payload `[{id, from, to}]` is the sole logic→presentation contract (GDD §3.6).

## 16. Blocked Movement

Blocked attempt outputs, exactly: 3-oscillation ±6 px horizontal shake away from the blocker (150 ms), `sfx_blocked` (100 ms low thud + noise tick), light haptic (iOS light impact; Android 10 ms amplitude 40), 2 gray puff motes. State changes: **none** — no rotation, no removal, no move increment, no undo push (R4). Input remains unlocked; retry is instant. The blocked-at cell always identifies the cause (fairness pillar).

## 17. Win Behavior

Living count reaches 0 (R8): `board_cleared` fires; the final escape's wave over zero survivors is a legal no-op. Sequence: win flock animation (12 confetti feathers + 5-bird silhouette gliding up-right, 1200 ms) + `sfx_win` marimba fanfare; Level Complete screen appears after a 600 ms beat (GDD §2.1 step 10, §7.6). Progress + stars (MVP: always 3, GDD §4.4) recorded; autosave (§25).

## 18. Deadlock Behavior

After each successful escape resolves (never mid-animation), if the board is non-empty and no living bird has a valid escape (Post-MVP compass: none of its four directions), the Deadlock screen appears (§21): coral-tinted overlay, bird-with-crossed-arrows icon, headline "The flock is stuck", explanation "No bird has a clear path", buttons Undo Last Move (primary when stack non-empty) / Restart / Back to Map — all free, none punitive (GDD §6.9). Deadlock at move 0 is impossible by validator gate 2; a diagnostics build seeing it offers Skip and logs the state key (GDD §6.9). Note: reaching deadlock is allowed play — detection informs, the game never prevents it.

## 19. Undo

Contract (GDD §3.9, §10.3): a full snapshot is pushed immediately before each successful escape mutates state; snapshot = living set `(id, type, row, col, dir)` + move counter (tiles/obstacles excluded — immutable). Undo pops one snapshot and restores byte-exactly; unlimited; free; instant (<16 ms); 120 ms crossfade + `sfx_undo` reverse swoosh (no reverse wave animation); blocked taps push nothing; button disabled when the stack is empty; undo never affects stars, never refunds tokens (Post-MVP), cannot cross a restart or level exit. Restart and level exit clear the stack.

## 20. Restart

Restores the initial level state. Confirmation modal ("Restart level? Your current board resets.") only when ≥1 move was made (GDD §3.9). Restart clears the undo stack and resets the star-relevant hint-usage counter for the attempt; hint tokens already spent remain spent (Post-MVP, GDD §10.4). During the resolution window, restart input is locked (GDD §16.4 edge matrix).

## 21. Screens: Pause, Deadlock, Level Complete (Overlays)

- **PAUSE** (GDD §6.6): 60% dim over the frozen board; Resume (primary), Restart, Settings, Quit to Map; auto-opens on focus loss; nothing needs pause logic (no timers) — the board simply stops accepting input.
- **DEADLOCK** (GDD §6.9): per §18 above.
- **LEVEL COMPLETE** (GDD §6.8): 40% dim + centered card; 3 stars pop with 200 ms elastic stagger (3-star runs play the confetti variant); "All 8 birds are free!", "Rescued 8/8", best time; buttons Replay (ghost), Map (ghost), Next (primary coral); world-final cleared level adds "World N unlocked" banner; catalog-final level shows "You freed the whole flock!" + stats teaser; Next loads the next level in <100 ms with no map round-trip.

## 22. Settings

Sections (GDD §6.7): Audio — Music slider, SFX slider, Haptics toggle; Display — Reduced Motion, Direction Glyphs, High-Contrast Palette; Language (Post-MVP dropdown; MVP ships EN); Data — Reset Progress (double confirmation: modal, then hold-to-confirm button 2 s); About — version, credits, privacy policy, terms. Every change applies instantly and autosaves. Reduced Motion default: auto-detect from OS, user-overridable (GDD §15.3).

## 23. Level Completion

Flow: last escape → win flock (1200 ms) → 600 ms beat → Level Complete overlay → stars (always 3 in MVP) → best time recorded → buttons (§21). Autosave on completion (§25). "Next" never force-returns to the map (GDD §2.1 step 12).

## 24. Level Progression

Sequential unlock only (FR-014). Level Select reflects cleared/current/locked node states; world tabs show locked/cleared states (§8). Stars gate nothing except Post-MVP cosmetics/achievements — never level access (GDD §9.2).

## 25. Save and Restore (Player-Visible Behavior)

- Progress persists across launches: unlocked levels/worlds, stars, best times, settings, stats (GDD §14.1).
- In-progress boards are deliberately not saved on quit; a level always restarts from its initial state (GDD §14.1) — matches undo-stack semantics.
- Corrupt save: the player sees a recovery toast telling the truth about what happened (bak restored, or fresh start); unlocks are never silently lost (GDD §14.2).

## 26. App Suspension and Resumption

- Focus loss: autosave (GDD §14.2 trigger: app pause) + Pause overlay auto-opens (GDD §6.6).
- Suspension during the resolution window: tweens pause; because logic completed instantly at commit time (§14 step 3), resume finishes presenting committed state; input unlocks per the window budget. If the OS killed the process mid-window, the next launch starts the level fresh (in-progress boards are not persisted, §25).
- Player taps during animation: dropped, not queued (GDD §3.4). Multiple rapid taps: only the first contact in the window processes.

## 27. Audio Behavior

10 SFX at documented triggers (GDD §8.3: tap 60 ms, escape 280 ms, rotate 180 ms, blocked 100 ms, win 1.2 s, star 120 ms, button 30 ms, hint 250 ms [Post-MVP], undo 200 ms, token 150 ms [Post-MVP]). Music: menu loop 84 BPM / gameplay loop 92 BPM; melody layer ducks −6 dB during resolution windows (bus side-chain, not code); win sting replaces the loop on Level Complete (GDD §8.4). Defaults: music 70%, SFX 80%, haptics on. Audio never gates progress; no audio-only cues; fully playable muted. **[PROPOSED DEC-011]**: iOS silent switch — music muted, SFX follow OS default.

## 28. Haptic Behavior

Escape: light. Blocked: medium (Android 10 ms @ amplitude 40). Stars: pattern. Single master toggle in Settings (GDD §15.1). Haptics never encode gameplay information alone — every haptic has a visual twin.

## 29. Accessibility Behavior

Direction glyphs overlay (bold Charcoal arrow, 70% opacity, legible at min cell size); high-contrast palette swap (WCAG-AA); color independence always on (shape twins for every state); reduced motion (halve durations; disable shake, particles, stagger, overshoot; logic timing unchanged); haptics toggle; touch targets ≥48 dp, cells ≥44 dp; one-handed reach (primary actions bottom 60%); audio independence. No accessibility option alters gameplay rules or solvability (GDD §15.3).

## 30. Loading and Failure States

Global patterns (GDD §6.0): service failures surface as toast + non-blocking card; gameplay never blocks on network (MVP has none). Empty-state pattern: lists never render blank — bird illustration + one line + one action. Level-load failure (impossible in shipped builds): full-screen Retry card. Corrupt save: recovery toast (§25). Asset integrity failure: Loading Retry card (§6).

## 31. Error Handling

Player-facing errors are always explainable and recoverable (fairness pillar): blocked taps identify the blocker cell; deadlock states the cause; recovery states state what was restored. Technical errors never crash the gameplay screen (Retry-card pattern). Diagnostics-only paths (deadlock at move 0) log state keys for the designer.

## 32. Edge Cases

From GDD §16.4 (all testable — IDs in [TEST_PLAN.md](TEST_PLAN.md)):

- Last-bird escape with empty wave (T15); full-row escape (column wave only); full-column escape (row wave only) (T34).
- Bird adjacent to boundary facing it: trivially clear (T02); two adjacent birds facing each other: deadlock (T16).
- Post-MVP reference: compass blocked in all 4 directions; compass in deadlock detection; 3-tile one-way chain; tile beneath a bird (occupant unaffected); double bird rotated exactly once (T09 asserts the defensive policy).
- Undo at depth 0 (disabled); restart during resolution window (input locked) (T41); restart confirmation absent at 0 moves.
- Save write interrupted → atomicity (T42); save version from the future → forward compatibility (T25).
- 14 birds on 8×8 within budget (T22); device rotation → portrait locked, no relayout; airplane mode → identical behavior (T33); OS font scale 120% + UI scale 115% (T36); 21:9 and 4:3 aspects fit the ≥44 dp rule (T37).

Additional unresolved-for-approval cases (no GDD basis — do not invent): none currently open beyond CR-002 (stagger cap) and CR-009 (safe areas), whose proposed resolutions live in [TDD.md](TDD.md) §38.

## 33. Screen Navigation

```mermaid
flowchart LR
    SPL[Splash] -->|1200ms or tap>600ms| MM[Main Menu]
    MM -->|Play fresh install| GP1[Gameplay: L1]
    MM -->|Play/Continue| LS[Level Select]
    LS -->|level node| GP[Gameplay]
    GP -->|pause btn or back| PZ[Pause overlay]
    PZ -->|Resume| GP
    PZ -->|Restart with confirm if >=1 move| GP
    PZ -->|Settings| ST[Settings]
    PZ -->|Quit to Map| LS
    GP -->|win| LC[Level Complete overlay]
    LC -->|Next <100ms| GP2[Gameplay: next level]
    LC -->|Replay| GP
    LC -->|Map| LS
    GP -->|deadlock| DK[Deadlock overlay]
    DK -->|Undo/Restart| GP
    DK -->|Back to Map| LS
    ST -->|back| MM
```

Back gesture: Android back / iOS edge-swipe pops one level everywhere (GDD §6.0). Every screen ≤3 taps from any other.

## 34. State Transition Diagrams

Gameplay lifecycle: see [TDD.md](TDD.md) §16 (authoritative GameController FSM). Player input handling:

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Validating: bird_tapped (input unlocked)
    Idle --> Idle: tap during lock -> DROPPED
    Validating --> Blocked: path invalid -> shake 150ms (state unchanged)
    Validating --> Resolving: path clear -> commit (snapshot, remove, wave)
    Resolving --> Idle: settled <=550ms, no end condition
    Resolving --> Won: living == 0
    Resolving --> Deadlocked: no valid escape remains
```

Escape operation and animation resolution: §14–15 above; the window (280 escape + 250 wave + 20 settle = 550 ms) is a hard budget; reduced-motion halves presentation durations but the unlock rule remains "logic + presentation finished"; solver request lifecycle and save/load lifecycle: [TDD.md](TDD.md) §26.

## 35. Functional Acceptance Criteria

Given/When/Then for every MVP feature are defined once, centrally, in [PRD.md](PRD.md) §24 (AC blocks: core grid, rotation wave, blocked attempt, win, deadlock, undo, restart, stars, progression, save/restore, animations, coach marks, pause/settings, audio/haptics, offline, level content). This FSD adds the interaction-level criteria below; both are verified by the test IDs in [TEST_PLAN.md](TEST_PLAN.md).

```text
Interaction: Bird tap during resolution
Given the board is mid-resolution (input locked)
When the player taps any bird
Then the tap is dropped (not queued), no state changes, and no second wave occurs.

Interaction: Rapid multi-tap
Given several near-simultaneous contacts
When they arrive within one resolution window
Then only the first is processed; all others are ignored.

Interaction: Undo while stack empty
Given zero successful escapes this attempt
When the player views the Undo button
Then it renders disabled and pressing it does nothing.

Interaction: Solver result after level change (Post-MVP Tier-3; contract defined now)
Given a solver request in flight for level A
When the player exits/changes level/restarts
Then the result is discarded by request_id mismatch, the player is refunded, and no UI mutation occurs.
```
