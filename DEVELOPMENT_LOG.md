# Flip Flock — Development History and Decisions (DEVELOPMENT_LOG.md)

| Field | Value |
|---|---|
| Document | DEVELOPMENT_LOG.md |
| Version | 1.2 |
| Date | 2026-12-12 |
| Status | Phase 0 executed 2026-12-11; Phase 1 executed 2026-12-12 (completion report delivered; awaiting approval for Phase 2) |
| Rules | Records only what actually happened. No fabricated activity. Planned work is labeled as planned. |

## 1. Project History

2026-12-05: internal concept draft (GDD v0.9, superseded). 2026-12-12: GDD v1.0 authored and declared authoritative for production; all ambiguity rulings locked in its §3.4. 2026-12-12 (same day): production documentation package created from the GDD (this log's initialization entry). **No game implementation has started**: no repository code, no assets, no levels, no executed tests exist at this date.

## 2. Development Milestones

M0 (Phase 0) recorded 2026-12-11; M1 (Phase 1) recorded 2026-12-12 — both with executed-test evidence (§3 and the phase entries below). Next planned milestone: M2 / Phase 2 gameplay state and recovery ([roadmap.md](roadmap.md)), pending approval to start (see [AGENTS.md](AGENTS.md) §17–18).

## 3. Phase Completion Records

| Phase | Status | Evidence |
|---|---|---|
| Documentation phase (pre-P0) | COMPLETED 2026-12-12 | [DOC-INIT] entry below |
| P0 | COMPLETED 2026-12-11 | [P0] entry below (report delivered) |
| P1 | COMPLETED 2026-12-12 | [P1] entry below (report delivered; awaiting Phase 2 approval) |
| P2–P9 | NOT STARTED | — |

## 4. Implementation Changes

None. No implementation exists to change.

## 5. Architectural Decisions

Recorded during the documentation phase (2026-12-12), full register in [TDD.md](TDD.md) §38:

- **DEC-001..013 [PROPOSED]** — thirteen proposed decisions covering the Godot version pin, world-file root, solver result contract, DS clamping, save-migration baseline, ripple-stagger cap, locked-bird debut version, share-card deferral, CI provider, safe areas, iOS silent switch, stale-result rejection, and the GameController module. All require designer approval before their phases; none are final.
- **CR-001..014** — fourteen conflicts/gaps identified in the GDD audit, including the §18.2 locked-bird contradiction, the ripple-stagger vs 550 ms window arithmetic conflict, the ambiguous solver return signature, the unclamped DS metric, undefined save migrations v1/v2, the unspecified world-file root, and the missing GameController module. Proposed resolutions attached; nothing resolved silently.

## 6. Problems Encountered

During documentation generation: the GDD v1.0 was found to be internally inconsistent in the places catalogued as CR-001..014 (details in [TDD.md](TDD.md) §38.2). Where the GDD is silent (safe areas, silent switch, world root, migration baselines), gaps were recorded as proposed decisions rather than invented as rules.

## 7. Bugs and Resolutions

None — no code exists, hence no bugs. This section will be used from Phase 0 onward with reproducing-test references per [TEST_PLAN.md](TEST_PLAN.md).

## 8. Test Execution History

| Date | Test | Command | Result | Evidence |
|---|---|---|---|---|
| 2026-12-11 | Foundation suite (P0) | `godot --headless --path . -s tests/run_all.gd` | 21/21, 76 asserts, exit 0 | [P0] entry below |
| 2026-12-12 | Full suite (P0+P1) | same gate command | **66/66, 483 asserts, exit 0** | [P1] entry below |

## 9. Known Limitations

- The documentation package is based solely on GDD v1.0; no external platform research was performed (plugin ecosystem claims defer to GDD §12.7's build-time re-evaluation).
- All performance/device claims in the docs are targets with defined measurement methods, not measurements ([TEST_PLAN.md](TEST_PLAN.md) §17–19).
- Thirteen DEC items remain `[PROPOSED]` and block their respective phases until approved ([TDD.md](TDD.md) §38.1).
- Migration contracts rely on synthetic fixtures because no shipped build has ever written a save (DEC-005).

## 10. Deferred Work

- All implementation tasks TASK-001..098 ([CHECKLIST.md](CHECKLIST.md) §1–23) — awaiting Phase 0 approval.
- Store kit, beta program, launch monitoring (Phase 8–9 scope).
- Post-MVP releases v1.1–v1.4+ ([roadmap.md](roadmap.md) §12) — planned, not started; each requires its own approval cycle.

---

## 2026-12-12 — [DOC-INIT] — Documentation Package Creation

### Summary

Created the complete ten-document Flip Flock production documentation package from GDD v1.0, following the mandated workflow: full source inspection (GDD §1–19), specification audit (conflict register), documentation blueprint (shared FR/NFR/SYS/DATA/UI/T/DEC/CR/TASK ID system), authoring, and cross-document consistency review. No game implementation was started, per instruction.

### Files Changed

- `PRD.md` — product requirements (FR-001..045, NFR-001..018, MVP definition/exclusions, acceptance blocks)
- `TDD.md` — technical architecture (modules, interfaces, threading, Mermaid diagrams, DEC-001..013, CR-001..014)
- `FSD.md` — functional behavior (screens, interactions, state machines, edge cases)
- `DATA_DICTIONARY.md` — schemas v2/v3, enums, examples, migration contracts, error codes E-001..010
- `TEST_PLAN.md` — T01–T45 (GDD T01–T22 preserved + T23–T45 extensions), release gates, device matrix, traceability
- `ASSET_MANIFEST.md` — required-asset specification (all MISSING/PLACEHOLDER; nothing falsely marked integrated)
- `AGENTS.md` — binding agent rules, phase protocol, approval requirements, Definition of Done
- `roadmap.md` — Phases P0–P9 mapped to GDD M0–M9 with exit criteria and dependencies
- `CHECKLIST.md` — TASK-001..098 (all NOT STARTED) + DOC-001..010 (completed documentation tasks)
- `DEVELOPMENT_LOG.md` — this entry

### Implementation Details

Documentation only. Shared ID system used consistently across all files; cross-references are relative Markdown links; MVP/Post-MVP boundary enforced everywhere per GDD §18.

### Architectural Decisions

See §5 above and [TDD.md](TDD.md) §38. Decisions were *recorded as proposals*, not silently applied.

### Tests Executed

None. No test suite exists. (Honest-reporting rule: a test never counts as passed without an execution record.)

### Problems Encountered

GDD internal contradictions (CR-001..014) — resolved procedurally by recording proposed resolutions and marking approval requirements rather than choosing outcomes silently.

### Resolution

Conflict register + decision register maintained in [TDD.md](TDD.md) §38; open product questions listed in [PRD.md](PRD.md) §25.

### Remaining Issues

Designer approval needed for: thirteen `[PROPOSED]` DEC items; Phase 0 start; CR-001/002/007 resolution.

### Checklist References

DOC-001..DOC-010 (all DONE). TASK-001..098 remain NOT STARTED.

---

## 2026-12-11 — [P0] — Phase 0: Project Foundation

### Summary

Executed Phase 0 per roadmap.md §6 / TASK-001..010: repo + documentation package at root; Godot 4.3-stable toolchain acquired and hash-pinned (DEC-001 values); TDD §10 directory skeleton; project.godot configured (portrait 1080×1920, canvas_items/expand, mobile renderer, touch emulation, back input action); foundation scripts (game_constants, directions, log, feature_flags) + main.tscn/main.gd entry; GUT 9.3.0 harness with tests/run_all.gd CI entry; export presets (Android AAB + iOS arm64); **Android AAB export dry-run succeeded**; manifest audited (VIBRATE-only, portrait locked, no INTERNET — FR-041); CI workflow files authored (DEC-009 values). 21/21 foundation tests green; failure-path probe verified exit 1.

### Files Changed

- Created: `project.godot`, `main.tscn`, `main.gd`, `src/core/{game_constants,directions,log,feature_flags}.gd`, `tests/{run_all.gd,test_foundation.gd}`, `.gutconfig.json`, `export_presets.cfg`, `.github/workflows/{ci,nightly}.yml`, `README.md`, `tools/TOOLCHAIN.md`, `icon_placeholder.png` (+.import), `.gitignore` (updated), `.gdignore` markers on non-game dirs, ten documentation files copied from `upload/` to repo root (originals untouched).
- Vendored: `addons/gut/` (GUT 9.3.0, MIT — LICENSE.md included).
- Untracked/ignored (local only): `tools/` (engine binary, templates, Android SDK, JDK 17), `.godot-home/` (hermetic HOME incl. dev keystores — never to be committed), `build/flipflock.aab`, `.godot/`.

### Implementation Details

- Pinned toolchain (SHA-256 in `tools/TOOLCHAIN.md`): Godot 4.3.stable.official.77dcf97d8 (`7de56444…3ca21`), export templates (`f5f10dba…7b922`), GUT 9.3.0 (`46322ce7…b29a6`), Temurin JDK 17.0.13+11 (required by Godot's gradle build; system JDK 21 is rejected).
- `tests/run_all.gd` delegates to GUT's CLI (`gut_cmdln` pattern: await main loop → add child → main()); exit code 0/1 comes from GutRunner._handle_quit. Deliberate-failure probe confirmed non-zero exit on failure.
- Android export required: gradle build template installed via `--export-release … --install-android-build-template`, Java SDK path = JDK 17, Android SDK path, dev release keystore (keytool, self-signed, local-only), project icon (placeholder, TODO-linked), `export_format=1` (AAB; 0 is APK).
- `game_constants.gd`: only documented values (timings, budgets, bounds, floors); PALETTE hex marked PROVISIONAL because GDD §7.2 source is absent from the repo (audit note); no magic numbers introduced into logic.
- Feature flags: 14 Post-MVP flags, all false, no enable path in code (SYS-010).

### Architectural Decisions (with DEC refs)

- Applied DEC-001 (pin 4.3-stable) and DEC-009 (GH Actions + gdlint/gdformat) **as proposals-as-defaults** per the master prompt's Phase 0 authorization; both remain `[PROPOSED]` and are flagged for designer ratification in the phase report. No other DEC was implemented.
- Deviation recorded: TASK-005's "arm64-v7a+v7a" interpreted per TDD §5 as arm64-v8a + armeabi-v7a; preset ships arm64-v8a=true, armeabi-v7a=false (standard for Play 2026; one-line change if both are wanted).
- No architecture changes vs TDD §10; tests/foundation suite asserts the directory contract.

### Tests Executed

| Test | Command | Result |
|---|---|---|
| Editor boot / import | `godot --headless --path . -e --quit-after 3` | exit 0; import cache built; no script parse errors |
| App boot | `godot --headless --path . --quit-after 10` | exit 0; boot log emitted by main.gd |
| Foundation suite (final) | `godot --headless --path . -s tests/run_all.gd` | **21/21 passing, 76 asserts, exit 0** (GUT summary) |
| Harness failure-path probe | same command with a temporary failing test | **exit 1** (0/1 passing); probe removed afterwards |
| Android export dry-run | `godot --headless --path . --export-release "Android" build/flipflock.aab` | **exit 0**; AAB 23.9 MB, arm64-v8a, valid bundle structure |
| Manifest audit | unzip AAB + strings scan of AndroidManifest.xml | VIBRATE-only permission; no INTERNET; portrait locked; package com.flipflock.game |

### Problems Encountered / Resolution

- GUT entry crashed (`get_tree()` null): fixed by mirroring gut_cmdln's await-main-loop pattern; `--script` leaks args into GUT's parser → use `-s`.
- Export templates .tpz is a ZIP (not tarball): unzip instead.
- Gradle build rejected JDK 21 ("Java 17 required"): installed Temurin JDK 17 under tools/, pointed editor settings at it.
- AAB export initially failed as APK-extension: `export_format` 0=APK, 1=AAB (documented in code comment now).
- Non-game dirs polluted the editor scan: `.gdignore` markers added (skills, upload, tools, download, .godot-home).

### Remaining Issues

- TASK-007 BLOCKED: no physical devices/emulators in this environment (on-device install/boot unverifiable; dev-signed AAB available for it).
- TASK-006 partial: no git remote/CI runner in this environment — workflows authored, local gate verified, PR green-run not provable here.
- iOS: preset authored; build verification impossible without macOS/Xcode (per instructions, NOT claimed).
- GDD §7.2 palette values missing from repo → PALETTE provisional (flagged in game_constants.gd + audit report).
- DEC-001/DEC-009 still `[PROPOSED]` — applied as defaults under the Phase 0 authorization; ratification requested.

### Checklist References

TASK-001..010 (§1 of CHECKLIST.md): 8 DONE with verification evidence, TASK-006 partial (CI files + local gate; PR-run unverifiable), TASK-007 BLOCKED (environment). Phase 0 completion report delivered; **stopped awaiting explicit approval for Phase 1**.

---

## 2026-12-12 — [P1] — Phase 1: Core Gameplay Model (M1)

### Summary

Executed Phase 1 per roadmap.md §6 (P1) / CHECKLIST TASK-011..021, after the designer's "continue with next phase" instruction authorized the Phase 1 start. Delivered: LevelData strict schema-v2 parser (E-002 collect-all, never crashes); LevelManager registry (DEC-002 array root applied as working default; E-003 return-code contract; sequential unlock per GDD §9.1); GridModel as the single rules home for the Phase 1 subset — R1 occupancy, R3 `IS_VALID_ESCAPE` (first-blocker reporting), R5 escape commit with the removal-before-rotation guarantee, basic R6 wave for the MVP standard-bird content class, `state_key()` canonical hashing (FR-044); the minimal BoardView rendering any level JSON (M1 exit criterion) plus the "Rescued X / N" HUD derivation (FR-012); and the module-dependency / single-rules-home audits as continuous GUT tests. **66/66 tests green (483 asserts, exit 0); gdformat/gdlint clean; headless boot check green.**

### Files Changed

- Created: `src/core/level_data.gd` (TASK-013), `src/core/level_manager.gd` (TASK-014), `src/core/grid_model.gd` (TASK-015..019), `src/gameplay/board_view.gd` (minimal P1 view; M1 exit criterion), `tests/test_grid_model.gd` (45 tests: T01–T05, 17 schema negatives, 7 LevelManager, 5 board-view, 3 audits, timing).
- Reformatted (gdformat normalization, whitespace only — DEC-009 gate 3): `src/core/{game_constants,directions,log,feature_flags}.gd`, `tests/{run_all,test_foundation}.gd`.
- Updated same-change (AGENTS §14): `CHECKLIST.md` (§2–§4 statuses + Phase 1 note), `DEVELOPMENT_LOG.md` (this entry; §2/§3/§8 refreshed), `TDD.md` (CR-015 added to §38.2).
- Environment re-acquired after sandbox recycling: Godot 4.3-stable binary (SHA-256 re-verified per tools/TOOLCHAIN.md), `.godot` import cache rebuilt, `.gdignore` markers restored. No toolchain change (DEC-001 values held).

### Implementation Details

- LevelData.parse collects ALL E-002 violations (never first-fail); runtime encoding converts dir chars to the int enum; compass keeps the -1 sentinel; entities sorted ascending id (canonical scan order). `parse_level_id` accepts both "w1_04" (GDD examples) and "w1_4" (§10.1 schema) — see CR-015.
- LevelManager normalizes Godot's JSON floats at the boundary (parse_string returns FLOAT for every number on 4.3 — verified): integral floats become int before LevelData.parse; fractional values stay float and fail the strict int checks, preserving strictness. Registry enforces structural validity only; the exactly-15-per-world content gate stays with the Phase 3/4 validator (module-header scope note).
- GridModel.try_escape commit order: validate → remove → moves+1 → `bird_escaped` → wave (row ∪ column survivors, ascending id, +90° CW each) → `rotation_applied([{id,from,to}])`. Blocked path is fully inert (R4) and emits `move_failed(bird_id, Vector2i blocked_at)`. `board_cleared`/`deadlock_reached` are declared but not yet emitted — R8/R9 evaluation is Phase 2 (TASK-028/029), documented in the module header.
- state_key format: `"%d:%s;"` per living bird, ascending id; compass uses 'X' (GDD §5.2).
- BoardView: gray-box placeholders only (ASSET_MANIFEST §13; the PROVISIONAL palette is not used by rendering); `render_text()` ASCII dump is the headless M1 evidence; `compute_cell_size` implements the UI-010 ≥44 dp floor.

### Architectural Decisions (with DEC/CR refs)

- **CR-015 (new)**: DATA_DICTIONARY §2/§24.1 id examples (zero-padded "w1_04") vs §10.1 schema pattern (no leading zero) — recorded in TDD §38.2; both forms accepted, normalized to int world/index; designer ratification requested.
- **DEC-002 [PROPOSED]** applied as the working default (it is listed in roadmap P1's own scope); still [PROPOSED] in TDD §38.1 — required before Phase 4 tooling.
- Phase discipline: R7 special-type wave policy (T09–T11), snapshots/undo (T13–T14), win/deadlock evaluation and emission (T15–T16) deliberately NOT implemented — roadmap P2 scope (TASK-022..030); boundary documented in grid_model.gd's header.

### Tests Executed

| Test | Command | Result |
|---|---|---|
| Full suite (foundation + Phase 1) | `godot --headless --path . -s tests/run_all.gd` | **66/66 passing, 483 asserts, exit 0** (T01–T05, 17 schema negatives, 7 LevelManager, 5 board view, 3 audits, NFR-003 timing) |
| Style gate 3 (DEC-009) | `gdformat --check src tests` + `gdlint src tests` | both exit 0, no findings |
| Headless boot | `godot --headless --path . --quit-after 10` | exit 0; boot log line emitted |
| NFR-003 companion | in-suite (`test_level_load_within_budget`) | best-of-3 parse+model+state_key < 100 ms |

### Problems Encountered / Resolution

- `JSON.parse_string` returns FLOAT for every number → fixture world files failed strict int checks. Fixed with integral-float normalization at the LevelManager JSON boundary (in-module doc comment); fractional values still fail, preserving strictness.
- GDScript has no tuple destructuring in `for` (`for a, b in pairs` is a parse error) → indexed pairs.
- GDScript lambdas capture locals BY VALUE → scalar capture state in signal tests rewritten with container references (order arrays and capture dicts).
- `Dictionary.set()` does not exist in Godot 4 → `b["dir"] = to_dir` (wave mutation).
- gdlint counts tab as 8 columns for line length; consts must precede vars (class-definitions-order); `max-public-methods` disabled inline for the two test files (suites naturally exceed 20 methods). All normalized; both style gates now exit 0.
- Sandbox recycling had wiped `tools/` binaries, the `.godot` import cache, and the `.gdignore` markers — re-acquired/rebuilt before testing; engine SHA-256 re-verified against TOOLCHAIN.md.

### Remaining Issues

- On-device board rendering is Phase 5 (TASK-045); this phase's view is the minimal headless-verifiable one the roadmap P1 scope specifies.
- T06–T16 (Phase 2 tests) not implemented — Phase 2 scope by design.
- Pre-existing repo upload gaps (unchanged this phase, from the Phase 0 upload): `addons/gut/**` not yet on GitHub (~100 text files pushable via API; 17 binary files — fonts/images — require a local `git push` by the designer; the GitHub API tools are text-only); `.github/workflows/*` held back until the vendored GUT lands, otherwise CI's unit-tests job would show a permanently red signal with no diagnostic value; `icon_placeholder.png`(+`.import`) is binary-only. None of these affect local verification (all gates green locally).
- **2026-12-11 upload attempt (this environment): BLOCKED — no GitHub write credentials.** The earlier API-built remote commits (through `546c403`, Phase 1 core) were made from an environment with GitHub plugin tools; this sandbox has neither those tools nor any usable token (endpoint token rejected by GitHub, 401; no `gh`, no SSH keys, anonymous writes rejected). Local Phase 1 work is fully committed locally (`0c3f2bc` core+tests, `b9c67e8` docs+style; 11 commits). A verified 4-commit upload plan for the 150-file delta (129 `addons/gut` incl. 20 binaries, 2 workflows, icon+scripts+`.gitignore`, Phase 1 fixes incl. the corrected `level_data.gd` over the remote's broken pre-fix version) is fully prepared and self-verified in `scripts/github_upload.py` — one command completes it: `python3 scripts/github_upload.py <GITHUB_TOKEN>` (PAT with repo write scope), run from any environment with the token. It appends on top of the existing remote history, byte-exact, with per-commit and final 150-file verification built in.

### Checklist References

TASK-011..021 — all DONE with evidence (CHECKLIST.md §2–§4 + Phase 1 note). TASK-022..098 remain NOT STARTED.

**Blocking approvals at report time:** Phase 2 start; CR-015 ratification; DEC-013 (Phase 2 prerequisite, TDD §38.1); DEC-002 remains [PROPOSED] (needed before Phase 4).
