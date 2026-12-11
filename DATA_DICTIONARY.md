# Flip Flock — Data Dictionary and Schema Specification

| Field | Value |
|---|---|
| Document | DATA_DICTIONARY.md |
| Version | 1.0 |
| Date | 2026-12-12 |
| Status | Initial issue; schema baseline = level schema v2, save schema v3 (GDD §13, §14) |
| Primary source | GDD v1.0 §3.1 (directions/coords), §3.9 (snapshots), §5.1–5.3 (solver state), §13 (level JSON), §14.1–14.2 (save) |
| Related | [TDD.md](TDD.md) · [FSD.md](FSD.md) · [TEST_PLAN.md](TEST_PLAN.md) |

## 1. Purpose and Conventions

One canonical definition of every serialized and runtime structure, precise enough to implement parsers, validators, migrators, and tests. Conventions: JSON `snake_case` field names as in GDD §13.1; GDScript `snake_case` identifiers; all indexes 0-based; durations in ms; `Required` = validation error if absent; strict mode = unknown fields are **errors** everywhere (GDD §13.1, typo protection for AI agents).

## 2. Naming Conventions

- Level files: `data/levels/w{world}.json` holding 15 level objects each (GDD §13.1). Root structure: **DEC-002 [PROPOSED]** — a JSON array of level objects; each object carries `world` and `index` so no wrapper is needed.
- Level IDs: `w{world}_{index}` (e.g., `w3_07`) — stable across content revisions; never reuse or renumber shipped IDs (persistence depends on them).
- Bird ids: integers, unique within a level, ascending scan order is the canonical determinism order (GDD §3.6).
- Assets: `category_name_variant_frame.png` (GDD §7.7); SFX: `sfx_<event>`; music: `music_<context>`.
- Error codes: `E-###` (§23).

## 3. ID Conventions

| Domain | Format | Stable across revisions | Source |
|---|---|---|---|
| World | int 1–8 | Yes | GDD §13.1 |
| Level | `w{world}_{index}`, index 1–15 | Yes — persistence keys | GDD §13.1 |
| Bird (in-level) | int, unique per level, 1–14 | Within a level version | GDD §13.1 |
| Tile / Obstacle | coordinate-addressed (row, col) | Yes | GDD §13.1 |
| Asset | manifest ASSET-xxx ([ASSET_MANIFEST.md](ASSET_MANIFEST.md)) | Yes | GDD §7.7 |
| Screen | enum names in [FSD.md](FSD.md) §33 | Yes | GDD §6 |
| Audio event | `sfx_*` / `music_*` | Yes | GDD §8.3–8.4 |
| Achievement (Post-MVP) | snake_case ids (GDD §9.3) | Yes | GDD §9.3 |
| SKU (Post-MVP) | `remove_ads`, `pack_*`, `bundle_supporter` | Yes | GDD §11.3 |

## 4. Coordinate Conventions

Cells addressed `(row, col)`, 0-based; `(0,0)` top-left; `row` increases downward; `col` rightward. In-bounds iff `0 <= row < rows and 0 <= col < cols` (GDD §3.1). Board sizes written rows×cols; published content 3×3–8×8 (schema permits 2×2–8×8 for testing, GDD §13.1).

## 5. Direction Representation

| Code | Name | Step (dRow, dCol) | JSON char | Glyph |
|---|---|---|---|---|
| 0 | UP | (−1, 0) | `U` | ^ |
| 1 | RIGHT | (0, +1) | `R` | > |
| 2 | DOWN | (+1, 0) | `D` | v |
| 3 | LEFT | (0, −1) | `L` | < |

CW rotation: `(dir + delta) mod 4`; delta 1 standard, 2 double (Post-MVP) (GDD §3.1, §3.6). Compass birds (Post-MVP): direction `null` in data; sentinel `X` in state keys (GDD §5.2). Runtime encoding is the int enum; JSON serialization uses the single char.

## 6. Entity Definitions

Entities are birds only (occupy cells, mutable direction). Tiles are floor properties (may share a cell with a bird); obstacles fully occupy a cell (GDD §3.1–3.2).

## 7. Bird Definitions

| Field | Type | Required | Default | Constraints | Description |
|---|---|---|---|---|---|
| id | int | yes | — | unique in level; 1–14 | canonical scan-order key |
| type | enum string | yes | `standard` | `standard` / `locked` / `double` / `compass` | behavior class (R7) |
| row | int | yes | — | 0..grid.rows−1; unique (row,col) across entities | 0-based row |
| col | int | yes | — | 0..grid.cols−1 | 0-based column |
| dir | enum char | conditional | — | `U`/`R`/`D`/`L`; REQUIRED for non-compass; MUST be absent for compass | facing (GDD §13.1) |

MVP content uses `standard` exclusively; other types are Post-MVP content behind flags (GDD §18). Compass birds in deadlock checks contribute an escape if any of the four directions validates (R9).

## 8. Tile Definitions (Post-MVP content; schema v2 fields exist now)

| Field | Type | Required | Default | Constraints | Description |
|---|---|---|---|---|---|
| row | int | yes | — | in bounds | 0-based row |
| col | int | yes | — | in bounds | 0-based column |
| kind | string | yes | — | `one_way` only | tile class |
| dir | enum char | yes (for one_way) | — | `U`/`R`/`D`/`L` | pass direction: blocks crossing flights whose direction differs (R3) |

Tiles never rotate, move, or get removed; they never affect occupancy (GDD §3.4, §3.10). Multiple tiles per level allowed.

## 9. Obstacle Definitions (Post-MVP content; schema fields exist now)

| Field | Type | Required | Default | Constraints | Description |
|---|---|---|---|---|---|
| row | int | yes | — | in bounds; must not collide with an entity or tile cell | 0-based row |
| col | int | yes | — | in bounds | 0-based column |
| kind | string | yes | — | `solid` only | blocks every flight through the cell (R3) |

## 10. Level Definitions (schema v2)

| Field | Type | Required | Default | Constraints | Description |
|---|---|---|---|---|---|
| version | int | yes | — | must equal 2 | schema version (GDD §13.1) |
| id | string | yes | — | pattern `w[1-8]_[1-9]|1[0-5]`; unique in file | stable id |
| world | int | yes | — | 1–8 | owning world |
| index | int | yes | — | 1–15 | position in world |
| name | string | no | id | non-empty | display name |
| grid.rows | int | yes | — | 2–8 | board rows |
| grid.cols | int | yes | — | 2–8 | board columns |
| entities | array | yes | — | 1–14 items | birds (§7) |
| tiles | array | no | [] | items per §8 | one-way tiles |
| obstacles | array | no | [] | items per §9 | solid obstacles |
| meta.difficulty | int | yes | — | 0–100 (clamp per DEC-004) | DS from validator (GDD §4.1) |
| meta.band | string | yes | — | tutorial/beginner/easy/medium/hard/expert | DS band label (GDD §4.1) |
| meta.mechanicTags | array | yes | [] | non-empty; strings | CI gate checks |
| meta.uniqueOrder | bool | yes | false | — | triggers solution-count verification (GDD §4.5 gate 6) |
| meta.authorNote | string | no | "" | — | design notes |
| validation | object | tool-written | — | hand edits rejected | CI-written: solvable, firstMoveBranching, forcedDepth, solverMs (GDD §13.1) |

Validation rules (strict): unknown fields = errors; unique entity cells; no entity/obstacle on same cell; `dir` presence per type; bounds; count caps. DS band gate: computed DS must land within the world's band ±10 (GDD §4.5 gate 4); teaching levels `firstMoveBranching >= 2` (gate 5); no initially deadlocked layout (gate 2).

### 10.1 Formal JSON Schema (level, v2 — normative for the validator)

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "FlipFlockLevel.v2",
  "type": "object",
  "additionalProperties": false,
  "required": ["version","id","world","index","grid","entities","meta"],
  "properties": {
    "version": { "const": 2 },
    "id": { "type": "string", "pattern": "^w[1-8]_(?:[1-9]|1[0-5])$" },
    "world": { "type": "integer", "minimum": 1, "maximum": 8 },
    "index": { "type": "integer", "minimum": 1, "maximum": 15 },
    "name": { "type": "string", "minLength": 1 },
    "grid": { "type": "object", "additionalProperties": false,
      "required": ["rows","cols"],
      "properties": { "rows": {"type":"integer","minimum":2,"maximum":8},
                      "cols": {"type":"integer","minimum":2,"maximum":8} } },
    "entities": { "type": "array", "minItems": 1, "maxItems": 14, "items": {
      "type": "object", "additionalProperties": false,
      "required": ["id","type","row","col"],
      "properties": {
        "id":  {"type":"integer","minimum":1},
        "type":{"enum":["standard","locked","double","compass"]},
        "row": {"type":"integer","minimum":0},
        "col": {"type":"integer","minimum":0},
        "dir": {"enum":["U","R","D","L"] } } } },
    "tiles": { "type": "array", "items": { "type":"object","additionalProperties": false,
      "required":["row","col","kind","dir"],
      "properties": { "row":{"type":"integer","minimum":0}, "col":{"type":"integer","minimum":0},
                      "kind":{"const":"one_way"}, "dir":{"enum":["U","R","D","L"]} } } },
    "obstacles": { "type": "array", "items": { "type":"object","additionalProperties": false,
      "required":["row","col","kind"],
      "properties": { "row":{"type":"integer","minimum":0}, "col":{"type":"integer","minimum":0},
                      "kind":{"const":"solid"} } } },
    "meta": { "type": "object", "additionalProperties": false,
      "required": ["difficulty","band","mechanicTags","uniqueOrder"],
      "properties": { "difficulty":{"type":"integer","minimum":0,"maximum":100},
        "band":{"enum":["tutorial","beginner","easy","medium","hard","expert"]},
        "mechanicTags":{"type":"array","items":{"type":"string"}},
        "uniqueOrder":{"type":"boolean"},
        "authorNote":{"type":"string"} } },
    "validation": { "type":"object",
      "required": ["solvable","firstMoveBranching","forcedDepth","solverMs"],
      "properties": { "solvable":{"type":"boolean"},
        "firstMoveBranching":{"type":"integer","minimum":0},
        "forcedDepth":{"type":"integer","minimum":0},
        "solverMs":{"type":"number","minimum":0} } }
  }
}
```

(Cross-field rules — conditional `dir`, unique cells, bounds vs grid — are enforced by the validator in addition to this schema.)

## 11. World Definitions

**DEC-002 [PROPOSED]** — `w{n}.json` root is a JSON array of exactly 15 level objects (world n, indexes 1–15). No wrapper object; world-level metadata (name, banner) lives in UI code/constants keyed by world id. Approval required (Phase 4); until approved, tooling MUST NOT assume a different root.

## 12. Runtime Game State

GridModel in-memory state (never serialized as a whole): rows, cols, entities (typed birds), tiles, obstacles (immutable), undo stack (§13), move counter (derived: `moves = initialBirdCount − livingCount`, GDD §5.1 — the stored counter is authoritative for snapshots, the identity holds for validation). Full description is a set of `(birdId, direction)` pairs for living birds over the static layout — this is the solver's state representation too.

## 13. Undo Snapshot

| Field | Type | Required | Description |
|---|---|---|---|
| birds | array | yes | `[{id, type, row, col, dir}]` — living set, exactly GDD §3.9 tuple contract; dir null for compass |
| moves | int | yes | move counter at snapshot time |

Pushed immediately before each successful escape mutates state (after validation, before removal). Tiles/obstacles excluded (immutable per level). Blocked taps push nothing. Restore is byte-exact; tests assert `state_key()` equality after round-trip (T13). Depth bound: ≤ bird count (each successful escape removes one bird), so the stack is naturally bounded at 14.

## 14. Solver Input

`Solver.solve_ex(initial: Dictionary, budget_ms: int)` — `initial` is an **immutable deep clone** produced by `GridModel.export_snapshot()`: `{rows, cols, birds, tiles, obstacles}` value Dictionary; never a live object reference (threading contract, [TDD.md](TDD.md) §25). `budget_ms` ∈ {2000 (Tier-3), 10000 (validation), 60000 (nightly)} (GDD §5.4).

## 15. Solver Output

**DEC-003 [PROPOSED]** structured result (GDD §5.3's sentinel contract preserved for tests):

| Field | Type | Values / meaning |
|---|---|---|
| status | enum | `SOLVED` · `UNSOLVABLE` (exhaustive proof) · `TIMEOUT` (budget expired — NEVER equal to unsolvable) · `INVALID_INPUT` · `INTERNAL_ERROR` |
| path | array | `[{bird_id, dir}]` — valid iff SOLVED; length == bird count N (optimality by construction, GDD §5.3); compass entries carry chosen dir |
| visited_states | int | size of the memoized `failed` set |
| elapsed_ms | int | measured wall time |
| budget_ms | int | requested budget |

Determinism: same input + budget → same path (child order: ascending id; compass dirs U,R,D,L) (T19). TIMEOUT: the level is held for redesign, never published (GDD §5.4).

## 16. Level Validation Output (validation report)

Per-level result of the pipeline (GDD §5.5), written into the level's `validation` block by CI only:

```json
{
  "level_id": "w1_04",
  "schema_valid": true,
  "rules_sane": true,
  "result": { "status": "SOLVED", "moves": 4, "visited_states": 21, "elapsed_ms": 4 },
  "analysis": { "firstMoveBranching": 2, "forcedDepth": 0, "uniqueOrder": false },
  "difficulty": { "computed": 12, "band": "tutorial", "in_band": true },
  "gates": ["schema","rules_sanity","solvable","band","teaching_branching"],
  "verdict": "PASS"
}
```

Nightly job emits one report per level plus a catalog summary (per-level solver ms, visited states) — the regression report (GDD §5.5 step 7).

## 17. Player Progression (runtime + persisted)

Per-level record: `{cleared: bool, stars: int 0–3, bestTimeSec: float|null}` (GDD §14.1). Unlock state: `unlockedWorld: int`, `lastLevelId: string`. MVP star rule: every completion writes stars 3, best never decreases (GDD §4.4). World unlock: all 15 levels of the previous world cleared (GDD §9.1).

## 18. Settings (persisted subset)

| Field | Type | Default | Constraints |
|---|---|---|---|
| music | float | 0.7 | 0.0–1.0 slider |
| sfx | float | 0.8 | 0.0–1.0 slider |
| haptics | bool | true | master toggle |
| reducedMotion | bool | OS auto-detect | user-overridable (GDD §15.3) |
| dirGlyphs | bool | false | direction glyph overlay |
| highContrast | bool | false | palette swap |
| language | string | `auto` | Post-MVP dropdown; MVP `auto`/`en` |

## 19. Save File Structure (schema v3)

Source GDD §14.1 (normative). File `user://save.json`, <20 KB, atomic write + `.bak` (GDD §14.2).

| Field | Type | Required | Description |
|---|---|---|---|
| schemaVersion | int | yes | must equal 3 at MVP launch |
| createdAt | ISO-8601 string | yes | first-launch timestamp (UTC) |
| progress.unlockedWorld | int | yes | 1–8 |
| progress.lastLevelId | string | yes | last played level id |
| progress.levels | map id→record | yes | per §17 |
| inventory.hintTokens | int | yes | 0–20 cap (Post-MVP economy; stored from v1.1) |
| inventory.skins / activeSkin / boardThemes / activeTheme | array/string | yes | defaults: `["classic"]` / `"classic"` / `["cream"]` / `"cream"` |
| achievements | array | yes | earned achievement ids (Post-MVP) |
| daily | object | yes | `lastCompleted` date, `streak`, `freezesLeftThisWeek` (Post-MVP use) |
| settings | object | yes | per §18 |
| stats | object | yes | escapes, blockedTaps, hintsUsed, playtimeSec, bestStreak |
| monetization | object | yes | `adFree`, `restored`, `ownedSkus` (Post-MVP use; MVP defaults false/false/[]) |

MVP writes: schemaVersion, createdAt, progress, inventory (defaults), achievements ([]), daily (defaults), settings, stats, monetization (defaults). Future/unknown fields on load: preserve known, default unknown, warn (forward compatibility, GDD §14.2).

## 20. Schema Versioning

- Level schema: current 2. Additive fields with defaults do NOT bump version; breaking changes bump and require a migrator + full catalog re-validation (GDD §13.1).
- Save schema: current 3, monotonic; forward-only migrators; never downgrade; higher-than-build versions load with defaults + warning (GDD §14.2).

## 21. Migration Contracts

**DEC-005 [PROPOSED]** — v3 is the baseline; no shipped build has ever written v1/v2 saves, so real legacy data cannot exist. The migrator framework is nevertheless implemented and tested against synthetic fixtures. Migration contract template:

```text
Migration: v(N) -> v(N+1)
Input: valid schema vN object
Transformation: [exact field renames/defaults/conversions]
Output: valid schema v(N+1) object
Failure: malformed input -> recovery ladder (bak -> defaults); never partial writes
```

- `v1 -> v2 [UNDEFINED — no historical schema exists; synthetic fixture only]` — fixture under `tests/fixtures/save_v1.json` defines a minimal legacy shape (e.g., pre-star record format) for exercising the chain. Pending approval (CR-005).
- `v2 -> v3 [UNDEFINED — synthetic fixture only]` — as above.
- `v3 (future)`: any v4+ save encountered by a v3 build → known fields preserved, unknown defaulted, WARN log, game proceeds (GDD §14.2 forward compatibility).
- Corrupted-file handling: parse fail → try `save.bak` → defaults + recovery toast; corrupt file kept as `save.corrupt` (GDD §14.2).
- Data preservation guarantee: unlockedWorld/stars/settings never silently reset while a parseable backup exists; purchases re-prove via store Post-MVP.

## 22. Validation Rules Summary

1. Strict mode: unknown fields = errors (levels and saves).
2. Level: bounds 2×2–8×8; 1–14 birds; unique ids; unique cells; no entity/obstacle collision; `dir` required for non-compass, absent for compass; world/index ranges; validation block CI-written only.
3. Save: schemaVersion int; progress shape; stars 0–3; sliders 0.0–1.0.
4. Snapshot (runtime): bird tuples complete; restore must reproduce `state_key()` byte-exactly (T13).
5. Solver input: produced only by `export_snapshot()`; worker never receives live references.

## 23. Error Codes

| Code | Name | Meaning | Handling |
|---|---|---|---|
| E-001 | E_JSON_PARSE | level/save JSON unparsable | Level: dev-only (bundled levels are gated); Save: recovery ladder |
| E-002 | E_SCHEMA_INVALID | strict-mode violation / out-of-range | Reject level in CI; save: warn + default field |
| E-003 | E_LEVEL_NOT_FOUND | id absent from registry | Retry card (impossible in shipped builds) |
| E-004 | E_SAVE_CORRUPT | save.json parse failure | Try bak → defaults; keep save.corrupt; toast |
| E-005 | E_SAVE_BACKUP_RESTORED | bak used | Honest toast (GDD §6.0) |
| E-006 | E_SAVE_FUTURE_VERSION | schemaVersion > build | Preserve known, default unknown, WARN |
| E-007 | E_SOLVER_BUDGET_EXCEEDED | status TIMEOUT | Level held for redesign; hints refund (Post-MVP) |
| E-008 | E_SOLVER_INVALID_INPUT | malformed snapshot (caller bug) | Assert in dev; INTERNAL_ERROR in release |
| E-009 | E_STALE_RESULT | request_id mismatch | Discard; no UI mutation; refund if hint |
| E-010 | E_MIGRATION_FAILED | migrator rejected input | Recovery ladder; never partial write |

## 24. Example Datasets

### 24.1 Basic level (3×3, GDD §13.2 — canonical example)

```json
{
  "version": 2, "id": "w1_04", "world": 1, "index": 4, "name": "First Flock",
  "grid": { "rows": 3, "cols": 3 },
  "entities": [
    { "id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R" },
    { "id": 2, "type": "standard", "row": 0, "col": 1, "dir": "D" },
    { "id": 3, "type": "standard", "row": 1, "col": 2, "dir": "U" },
    { "id": 4, "type": "standard", "row": 2, "col": 0, "dir": "L" }
  ],
  "tiles": [], "obstacles": [],
  "meta": { "difficulty": 12, "band": "tutorial", "mechanicTags": ["standard"],
            "uniqueOrder": false,
            "authorNote": "Teaches row wave after the first escape (3.7 Example 1)" },
  "validation": { "solvable": true, "firstMoveBranching": 2,
                  "forcedDepth": 0, "solverMs": 4 }
}
```

(Additional canonical level examples with multiple standard birds, locked birds, one-way tiles/doubles, and the 8×8 expert excerpt: GDD §13.2–13.5, reproduced in the repository GDD source; they conform to §10.1 and need not be duplicated here. Illustrative `validation` values are solver-written at CI time.)

### 24.2 World file (DEC-002 [PROPOSED] root)

```json
[
  { "version": 2, "id": "w2_01", "world": 2, "index": 1, "...": "level object 1" },
  { "version": 2, "id": "w2_02", "world": 2, "index": 2, "...": "level object 2" }
]
```

(15 objects per world file; ellipsis marks the standard level body per §10.1.)

### 24.3 Player save (v3)

```json
{
  "schemaVersion": 3,
  "createdAt": "2026-12-12T09:14:22Z",
  "progress": {
    "unlockedWorld": 2,
    "lastLevelId": "w2_06",
    "levels": {
      "w1_01": { "cleared": true, "stars": 3, "bestTimeSec": 18.4 },
      "w2_06": { "cleared": false, "stars": 0, "bestTimeSec": null }
    }
  },
  "inventory": { "hintTokens": 0, "skins": ["classic"], "activeSkin": "classic",
                 "boardThemes": ["cream"], "activeTheme": "cream" },
  "achievements": [],
  "daily": { "lastCompleted": null, "streak": 0, "freezesLeftThisWeek": 1 },
  "settings": { "music": 0.7, "sfx": 0.8, "haptics": true,
                "reducedMotion": false, "dirGlyphs": false,
                "highContrast": false, "language": "auto" },
  "stats": { "escapes": 412, "blockedTaps": 96, "hintsUsed": 0,
             "playtimeSec": 5420, "bestStreak": 0 },
  "monetization": { "adFree": false, "restored": false, "ownedSkus": [] }
}
```

(Consistent variant of GDD §14.1's illustrative sample — CR-010 recorded the sample-data inconsistency in the GDD; this example is internally consistent.)

### 24.4 Undo snapshot

```json
{
  "birds": [
    { "id": 1, "type": "standard", "row": 0, "col": 0, "dir": 3 },
    { "id": 3, "type": "standard", "row": 1, "col": 2, "dir": 0 },
    { "id": 4, "type": "standard", "row": 2, "col": 0, "dir": 3 }
  ],
  "moves": 1
}
```

(From GDD §3.7 Example 1 after step 2: bird 2 escaped; runtime directions are int enums per §5.)

### 24.5 Solver result

```json
{
  "status": "SOLVED",
  "path": [ { "bird_id": 2, "dir": 2 }, { "bird_id": 3, "dir": 0 },
            { "bird_id": 4, "dir": 3 }, { "bird_id": 1, "dir": 3 } ],
  "visited_states": 21, "elapsed_ms": 4, "budget_ms": 10000
}
```

(Path for GDD §3.7 Example 1: B↓, C↑, D←, then A after its wave rotation — 4 moves for 4 birds.)

### 24.6 Validation report

See §16 (canonical shape).

### 24.7 Settings extract

```json
{ "music": 0.7, "sfx": 0.8, "haptics": true, "reducedMotion": false,
  "dirGlyphs": true, "highContrast": false, "language": "auto" }
```
