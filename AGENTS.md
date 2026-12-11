# Flip Flock — AI Coding Agent Instructions (AGENTS.md)

| Field | Value |
|---|---|
| Document | AGENTS.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Binding for all AI coding agents (Cursor, Claude Code, Codex, etc.) and human collaborators |
| Related | [PRD.md](PRD.md) · [TDD.md](TDD.md) · [FSD.md](FSD.md) · [DATA_DICTIONARY.md](DATA_DICTIONARY.md) · [TEST_PLAN.md](TEST_PLAN.md) · [roadmap.md](roadmap.md) · [CHECKLIST.md](CHECKLIST.md) · [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) |

## 1. Project Overview

Flip Flock is a grid-escape logic puzzle (Godot 4.3, GDScript; Android + iOS). Players tap birds to escape along clear paths; each escape rotates the escapee's row and column 90° CW. One rules module (`GridModel`, GDD §3 R1–R10) powers the game, the solver, the validator, and every test. Development is solo + AI agents, phase-gated, offline-first in the MVP. The authoritative design reference is the GDD v1.0 (repository: `scripts/gdd_parts/`, built PDF in `download/`); this documentation package operationalizes it.

## 2. Agent Responsibilities

Deliver small, testable, documented increments inside the current approved phase only: read specs → plan → implement → test → report → update tracking docs. The agent is accountable for traceability (requirement IDs in commits/tests) and honest reporting of anything unfinished.

## 3. Authoritative Documentation Hierarchy

1. GDD §3 gameplay rules (R1–R10) + §3.4 final rulings — never re-implemented from paraphrase.
2. This package: [FSD.md](FSD.md) (behavior), [DATA_DICTIONARY.md](DATA_DICTIONARY.md) (schemas), [TDD.md](TDD.md) (architecture/contracts), [TEST_PLAN.md](TEST_PLAN.md) (verification).
3. [PRD.md](PRD.md) (scope/priorities), [roadmap.md](roadmap.md) (sequence/gates), [CHECKLIST.md](CHECKLIST.md) (task status).
4. Approved DEC entries in [TDD.md](TDD.md) §38.1.
5. Anything else (chat history, memory, prior drafts) is non-authoritative.

If two sources conflict: stop, log a CR entry in [TDD.md](TDD.md) §38.2, and request a decision. A technical recommendation (e.g., DEC `[PROPOSED]`) is never an approved rule.

## 4. Technology Constraints

- Godot 4.3-stable pinned per DEC-001; GDScript only (no C#). No new dependencies without approval.
- Pure-logic core in `src/core` — zero SceneTree references (GDD §12.2).
- MVP: zero network calls, no ad/IAP/analytics SDKs linked (GDD §12.7). Post-MVP integrations go behind the documented provider interfaces and stay flag-off.
- Never use `bun run build`-style shortcuts or unpinned engine versions; builds and tests run headless: `godot --headless --script tests/run_all.gd`.

## 5. Architecture Rules

- Rules R1–R10 exist ONLY in `GridModel` (GDD §12.3). Solver, views, validator, tests import it — never duplicate, never "optimize a copy".
- Views render committed state via signals; they never write to the model ([TDD.md](TDD.md) §9–12).
- Logic timing is instant; animation never feeds back into rules (GDD §3.6).
- Worker threads touch only immutable snapshots and return via `call_deferred` ([TDD.md](TDD.md) §25).
- Post-MVP modules live behind feature flags and MUST NOT appear in MVP import graphs.
- Data access to levels only via LevelManager; persistence only via SaveManager.

## 6. Gameplay Implementation Rules

- R5: removal before rotation. R6: simultaneous wave; sets are disjoint; escapee excluded. Defensive policy: a bird rotates at most once per wave (GDD §3.4).
- R4: blocked attempts change nothing (no move, no snapshot, no rotation) — the only outputs are the shake, sound, and light haptic.
- R9 deadlock is evaluated only after an escape resolves, never mid-animation.
- Undo snapshots per the §3.9 contract: living `(id, type, row, col, dir)` tuples + move counter; restore must be byte-exact (`state_key()` equality).
- Input during the resolution window is dropped, not queued; window ≤550 ms ([FSD.md](FSD.md) §34).
- Any behavior not specified in the GDD/FSD is escalated, not invented (GDD front matter).

## 7. Data Handling Rules

- All serialized data is validated strictly: unknown fields are errors (GDD §13.1). Level parsing per [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §10; saves per §19.
- Level IDs `w{world}_{index}` are stable persistence keys: never renumber, never reuse.
- `validation` blocks in level JSON are CI-written; hand edits are rejected (GDD §13.1).
- Saves are atomic (tmp + rename + bak) with the recovery ladder (GDD §14.2); never write non-atomic save paths.
- Schema changes require a DEC entry + migrator + re-validation; additive-with-defaults does not bump the version.

## 8. Coding Conventions

GDScript style: `snake_case` files/functions, `PascalCase` classes, typed signatures everywhere possible; no magic numbers — constants live in `game_constants.gd`. Signals per [TDD.md](TDD.md) §28; interfaces per §29. Keep functions small; no logic in `_process` (views use tweens/signals).

## 9. Naming Conventions

Modules/files per [TDD.md](TDD.md) §10; assets per [ASSET_MANIFEST.md](ASSET_MANIFEST.md) §2; requirement IDs FR/NFR/SYS/DATA/UI, test IDs Txx, task IDs TASK-xxx, decisions DEC-xxx, conflicts CR-xxx — never invent new ID namespaces.

## 10. Error Handling

Core returns typed failures (bools/result enums + `push_error` in dev); presentation degrades via the 6.0 toast+card pattern; no crashes from bad data in shipped builds (Retry-card pattern, GDD §6.5). Error codes E-001..E-010 per [DATA_DICTIONARY.md](DATA_DICTIONARY.md) §23. Failed tests are never swallowed.

## 11. Testing Requirements

- New functionality ships with tests (GUT, headless) mapped to TEST IDs; regressions get reproducing tests before closure.
- After any change: run the full headless suite + full-catalog validation when `src/core` or `data/levels` is touched (GDD §16.3). Commands and results go in the report.
- **Never claim a test passed without executing it.** Never delete a test to make a build pass.

## 12. Asset Integration Rules

Follow [ASSET_MANIFEST.md](ASSET_MANIFEST.md): exact paths/names, import settings, atlas packing; placeholders only per §13 policy (dimensions/contrast correct, TODO-tagged, never shipped); licenses recorded with evidence; no invented filenames for existing assets — mark status honestly (MISSING/PLACEHOLDER/INTEGRATED).

## 13. Git and Repository Rules

Small, single-purpose commits referencing requirement/task IDs (e.g., `TASK-034 FR-006 wave disjointness tests`). No force-push to shared branches; release tags only from green CI. Never commit secrets, store credentials, or large binaries (assets enter via the import pipeline, source art in a separate art repo/folder as decided by the designer). Update docs in the same PR as the behavior change they describe.

## 14. Documentation Maintenance

When behavior, architecture, interfaces, or data contracts change: update the affected doc(s) in the same PR, record the decision (DEC) in [TDD.md](TDD.md) §38.1, log the work in [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md), and keep [CHECKLIST.md](CHECKLIST.md) statuses honest. Cross-document consistency rules (master prompt §7) apply: no silent overrides, unresolved items link to the CR register.

## 15. Security and Privacy Rules

MVP: no network permission, no accounts, no PII, no analytics (GDD §12.7). Post-MVP: opt-in PII-free analytics behind flags; IAP grants idempotent with receipt restore. Content rating E/4+; family-category rules (no gacha/loot boxes/real-money randomness, GDD §11.5). Do not introduce network dependencies into the offline MVP.

## 16. Prohibited Actions

The agent MUST NOT: silently invent gameplay rules; change authoritative mechanics without approval; implement Post-MVP features before the MVP gate (or their scheduled version); rewrite unrelated modules without justification; duplicate GridModel rules in the solver or UI; ignore or delete failing tests; replace real implementations with permanent placeholders; introduce unnecessary networking; add monetization integrations to the MVP; make undocumented schema changes or renumber stable IDs; start a new development phase without explicit approval; interpret silence as approval.

## 17. Phase-Based Development Protocol

Development follows [roadmap.md](roadmap.md) phases (mapped to GDD milestones M0–M9). For every phase:

1. Inspect the existing implementation and relevant specs.
2. Identify the requirement IDs, tasks, and DEC items in scope (including any `[PROPOSED]` DEC blocking the phase — get approval first).
3. Explain the planned changes before implementing.
4. Wait for approval where the phase requires it (all phase starts, plus any DEC/CR).
5. Implement only the approved phase scope.
6. Run the relevant tests (headless suite; catalog validation when core/levels touched).
7. Report changed files.
8. Report test results with evidence.
9. Update [CHECKLIST.md](CHECKLIST.md) (statuses + verification notes).
10. Update [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) (actual work only).
11. Present the phase completion report.
12. **Stop and wait for approval before the next phase.**

## 18. Approval Requirements

Explicit "yes" from the designer is required for: starting any phase; resolving any CR; treating any `[PROPOSED]` DEC as final; changing interfaces in [TDD.md](TDD.md) §29; touching R1–R10 semantics; MVP-scope changes; schema changes; stable-ID changes. Anything else defaults to "propose, don't do".

## 19. Definition of Done

A feature is done only when: requirements satisfied (FR/NFR refs); implementation present; relevant tests exist AND were executed green; no known critical regression remains; documentation updated; edge cases handled ([FSD.md](FSD.md) §32); the feature verified within its intended scope; checklist task marked DONE with the verification method recorded.

## 20. Agent Reporting Format

Every work report uses this structure (mirrors [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) entries):

```markdown
## YYYY-MM-DD — [Phase ID] — [Short Title]
### Summary / Files Changed / Implementation Details
### Architectural Decisions (if any, with DEC refs)
### Tests Executed (name, command, result, evidence link)
### Problems Encountered / Resolution / Remaining Issues
### Checklist References (TASK-xxx)
```

Rules: no fabricated activity; planned work is labeled as planned; failed tests recorded honestly; the report ends with the current blocking approvals (if any).
