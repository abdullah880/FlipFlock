# Flip Flock

"Free one. Spin the rest." A level-based, single-player grid-escape logic puzzle for Android and iOS. Portrait-only, offline-first, built in Godot 4.3-stable with GDScript.

Tap a bird; if its straight path to the board edge is clear it escapes — and every remaining bird in its row and column rotates 90° clockwise. Each rescue rewrites the board; the puzzle is freeing the flock in the right order.

## Project layout

- `PRD.md` / `TDD.md` / `FSD.md` / `DATA_DICTIONARY.md` / `TEST_PLAN.md` / `ASSET_MANIFEST.md` / `AGENTS.md` / `roadmap.md` / `CHECKLIST.md` / `DEVELOPMENT_LOG.md` — the production documentation package (authoritative; read `AGENTS.md` first if you are an AI coding agent).
- `project.godot` — Godot 4.3-stable project; portrait 1080×1920, canvas_items/expand.
- `src/core/` — pure headless logic (constants, directions, logging, feature flags; GridModel etc. arrive by phase).
- `src/gameplay/`, `src/ui/`, `src/services/` — presentation and services (later phases).
- `tests/` — GUT suite; run with the command below.
- `tools/TOOLCHAIN.md` — pinned engine/test-framework hashes (DEC-001).

## Development phase

Phase 0 (project foundation) is COMPLETE pending approval — see `CHECKLIST.md` and `DEVELOPMENT_LOG.md` for verified status. Development is phase-gated per `roadmap.md`: no phase starts without explicit approval (AGENTS.md §17–18).

## Running tests

```bash
godot --headless --path . -s tests/run_all.gd
```

(With the pinned toolchain in `tools/`: `./tools/godot/godot --headless --path . -s tests/run_all.gd`. Exit 0 = green.)

## Offline posture

The MVP performs zero network calls (GDD §12.7 / FR-041). The Android build carries no INTERNET permission (manifest-audited). No analytics, ads, IAP, or accounts in v1.0.
