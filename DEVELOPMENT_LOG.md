# Flip Flock — Development History and Decisions (DEVELOPMENT_LOG.md)

| Field | Value |
|---|---|
| Document | DEVELOPMENT_LOG.md |
| Version | 1.1 |
| Date | 2026-12-11 |
| Status | Phase 0 executed 2026-12-11 (completion report delivered; awaiting approval for Phase 1) |
| Rules | Records only what actually happened. No fabricated activity. Planned work is labeled as planned. |

## 1. Project History

2026-12-05: internal concept draft (GDD v0.9, superseded). 2026-12-12: GDD v1.0 authored and declared authoritative for production; all ambiguity rulings locked in its §3.4. 2026-12-12 (same day): production documentation package created from the GDD (this log's initialization entry). **No game implementation has started**: no repository code, no assets, no levels, no executed tests exist at this date.

## 2. Development Milestones

None reached yet. First planned milestone: M0 / Phase 0 project foundation ([roadmap.md](roadmap.md)), pending designer approval to start (see [AGENTS.md](AGENTS.md) §17–18).

## 3. Phase Completion Records

| Phase | Status | Evidence |
|---|---|---|
| Documentation phase (pre-P0) | COMPLETED 2026-12-12 | This entry; files listed below |
| P0–P9 | NOT STARTED | — |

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
| 2026-12-12 | — | none | No tests have been executed; no test suite exists yet | n/a |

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
