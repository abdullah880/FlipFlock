# gdlint: disable=max-public-methods
# grid_model.gd — the ONLY home of rules R1–R10 (GDD §12.3; TDD §12 rule 2).
# No other module may duplicate rule logic; solver, views, validator and tests
# import GridModel (SYS-002 / TASK-012).
#
# Phase 1 scope (roadmap P1 / TASK-015..019 / PRD FR-001..FR-005, FR-044):
#   R1  occupancy (birds + solid obstacles; one bird max per cell)
#   R3  IS_VALID_ESCAPE — scan from the cell AFTER the bird to the boundary;
#       first blocker reported as BLOCKED_AT(r,c); boundary-facing = trivially
#       clear (FR-001, GDD §3.5, FSD §13)
#   R5  escape commit: removal BEFORE rotation, moves += 1 (FR-005, GDD §3.6)
#   R6  basic wave for the MVP standard-bird content class: every living bird
#       sharing the escapee's row or column rotates +90° CW exactly once; the
#       escapee is already removed (excluded); row and column sets are disjoint
#       by construction (the shared cell was just vacated — GDD §3.4 ruling)
#   state_key() canonical hashing (GDD §5.2 / FR-044)
#
# Phase 2 lands (roadmap P2 / TASK-024..029 / PRD FR-006..FR-011, FR-045):
#   R7 special-type wave policy, merged-but-flagged per GDD §18.2 (content is
#      Post-MVP behind FeatureFlags; the code paths are MVP-tested by T09–T11):
#      double birds rotate +180° (+2) exactly once per wave; locked birds are
#      skipped (direction unchanged); compass birds are skipped (no direction).
#      A bird is rotated at most once per wave (GDD §3.4 defensive policy).
#   §3.9 snapshot contract: pushed before every successful escape; contents
#      living (id, type, row, col, dir) tuples + move counter (tiles/obstacles
#      excluded — immutable per level); restore is byte-exact (T13/T14).
#   R8 win: living count 0 → board_cleared; the final empty wave is a legal
#      no-op (T15). R9 deadlock: non-empty + no valid escape, evaluated ONLY
#      post-resolution inside the commit path — never mid-animation, never on
#      restore (T16; GDD §3.3 R9, FSD §18).
#   Compass escape API (TDD §29 MVP-safe stub; T11): valid_compass_dirs +
#      try_compass_escape validate all four directions via the same R3 scan.
#
# Special-type escape semantics boundary: escape validation/commit for double
# and locked birds is IDENTICAL to standard birds (R3/R5 unchanged) — only
# their WAVE policy differs (R7). Tap-blocking semantics for locked birds
# arrive with v1.1 content (DEC-007); nothing is invented here (AGENTS §16).
#
# Pure RefCounted — no SceneTree references; constructible headless (TDD §3).
# Signals per TDD §28 (normative contract). Threading: main thread only (§25).

class_name GridModel
extends RefCounted

signal bird_escaped(bird_id: int)
signal rotation_applied(changes: Array)  # [{id: int, from: int, to: int}]
signal move_failed(bird_id: int, blocked_at: Vector2i)
signal board_cleared  # R8 — emitted in the commit path when living count hits 0 (TASK-028)
signal deadlock_reached  # R9 — emitted post-resolution only (TASK-029; never mid-animation)

var _rows: int = 0
var _cols: int = 0
var _birds: Array[Dictionary] = []  # living; ascending id; {id, type, row, col, dir}
var _tiles: Array[Dictionary] = []
var _obstacles: Array[Dictionary] = []
var _moves: int = 0
var _initial_count: int = 0
var _undo_stack: Array[Dictionary] = []  # §3.9 snapshots; pushed before each successful escape
var _initial: Dictionary = {}  # snapshot of the loaded state — the restart contract (FR-011)


func _init(level: LevelData) -> void:
	_rows = level.rows
	_cols = level.cols
	_tiles = level.tiles.duplicate(true)
	_obstacles = level.obstacles.duplicate(true)
	for e in level.entities:
		_birds.append(e.duplicate(true))
	_birds.sort_custom(func(a, b): return a.get("id") < b.get("id"))
	_initial_count = _birds.size()
	_initial = snapshot()


# --- Queries (views/tests read state through these; no external writes) --------


func rows() -> int:
	return _rows


func cols() -> int:
	return _cols


func moves() -> int:
	return _moves


func living_count() -> int:
	return _birds.size()


func total_birds() -> int:
	return _initial_count


## FR-012 identity surface: rescued = total - living; identical to moves()
## (each successful escape removes exactly one bird and adds exactly one move).
func rescued_count() -> int:
	return _initial_count - _birds.size()


func all_birds() -> Array:
	return _birds.duplicate(true)


func tiles() -> Array:
	return _tiles.duplicate(true)


func obstacles() -> Array:
	return _obstacles.duplicate(true)


## Living bird record by id (copy; empty Dictionary when unknown).
func get_bird(bird_id: int) -> Dictionary:
	var found: Dictionary = _find_bird(bird_id)
	if found.is_empty():
		return {}
	return found.duplicate(true)


## Living bird occupying (row, col), or {} (R1: one bird max per cell).
func bird_at(row: int, col: int) -> Dictionary:
	for b in _birds:
		if b.get("row") == row and b.get("col") == col:
			return b.duplicate(true)
	return {}


## R1 occupancy: living bird or solid obstacle at (row, col)? Tiles never occupy.
func is_cell_occupied(row: int, col: int) -> bool:
	for b in _birds:
		if b.get("row") == row and b.get("col") == col:
			return true
	for o in _obstacles:
		if o.get("row") == row and o.get("col") == col:
			return true
	return false


## IS_VALID_ESCAPE (R3 / FR-004 / GDD §3.5 / FSD §13). Scans every cell strictly
## after the bird, to the boundary, in its facing direction; O(rows+cols).
## Returns {valid: bool, blocked_at: Vector2i}; blocked_at is the FIRST blocker
## cell (drives shake direction + Tier-2 hint text) or (-1,-1) when clear.
## A boundary-facing bird scans zero cells: trivially clear (FR-001).
func is_valid_escape(bird_id: int) -> Dictionary:
	var bird: Dictionary = _find_bird(bird_id)
	if bird.is_empty():
		push_error("GridModel.is_valid_escape: unknown bird id %d" % bird_id)
		return {"valid": false, "blocked_at": Vector2i(-1, -1)}
	var dir: int = bird.get("dir")
	if not Directions.is_valid(dir):
		# Compass entities carry no facing direction (Post-MVP content; TDD §29
		# MVP-safe stub). MVP levels contain standard birds only.
		push_error(
			(
				"GridModel.is_valid_escape: bird %d has no facing direction (compass is Post-MVP content)"
				% bird_id
			)
		)
		return {"valid": false, "blocked_at": Vector2i(-1, -1)}
	return _scan_path(bird.get("row"), bird.get("col"), dir)


## R3 scan shared by every escape validation (standard tap, compass swipe,
## deadlock evaluation). Scans from the cell AFTER (from_row, from_col) toward
## the boundary in `dir`; returns {valid, blocked_at} exactly like
## is_valid_escape. Pure — mutates nothing.
func _scan_path(from_row: int, from_col: int, dir: int) -> Dictionary:
	var step := Directions.step(dir)
	var r: int = from_row + step.x
	var c: int = from_col + step.y
	while r >= 0 and r < _rows and c >= 0 and c < _cols:
		if _is_blocked(r, c):
			return {"valid": false, "blocked_at": Vector2i(r, c)}
		r += step.x
		c += step.y
	return {"valid": true, "blocked_at": Vector2i(-1, -1)}


func has_valid_escape(bird_id: int) -> bool:
	return is_valid_escape(bird_id).get("valid", false)


## Attempts an escape (R2/R3 validate, R5 commit, GDD §3.6, FSD §14).
## On success: snapshot pushed FIRST (§3.9/§19 — immediately before any
## mutation), then removal BEFORE rotation, moves += 1, wave applied
## atomically, bird_escaped then rotation_applied emitted, end conditions
## evaluated (win first, then deadlock — FSD §14). Returns true.
## On a blocked path (R4): NOTHING changes — move_failed(bird_id, blocked_at)
## emitted, returns false. No snapshot push, no rotation, no move increment.
func try_escape(bird_id: int) -> bool:
	var bird: Dictionary = _find_bird(bird_id)
	if bird.is_empty():
		push_error("GridModel.try_escape: unknown bird id %d" % bird_id)
		return false
	var check := is_valid_escape(bird_id)
	if not check.get("valid", false):
		move_failed.emit(bird_id, check.get("blocked_at"))
		return false
	_commit_escape(bird)
	return true


## Compass escape (TDD §29 MVP-safe stub / T11 / PRD FR-105, v1.3 content):
## validates the swiped direction with the same R3 scan and, when clear,
## commits through the identical path as a standard escape. Non-compass birds
## and invalid directions are rejected with push_error + false (TDD §29).
func try_compass_escape(bird_id: int, dir: int) -> bool:
	var bird: Dictionary = _find_bird(bird_id)
	if bird.is_empty():
		push_error("GridModel.try_compass_escape: unknown bird id %d" % bird_id)
		return false
	if bird.get("type") != "compass":
		push_error(
			(
				"GridModel.try_compass_escape: bird %d is type '%s', not compass"
				% [bird_id, bird.get("type")]
			)
		)
		return false
	if not Directions.is_valid(dir):
		push_error("GridModel.try_compass_escape: invalid direction %d" % dir)
		return false
	var check := _scan_path(bird.get("row"), bird.get("col"), dir)
	if not check.get("valid", false):
		move_failed.emit(bird_id, check.get("blocked_at"))
		return false
	_commit_escape(bird)
	return true


## All four directions a compass bird could escape in right now (T11).
## Canonical order U, R, D, L (GDD §5.4 determinism). Non-compass or unknown
## ids: push_error + empty Array (TDD §29 input validation).
func valid_compass_dirs(bird_id: int) -> Array:
	var bird: Dictionary = _find_bird(bird_id)
	if bird.is_empty():
		push_error("GridModel.valid_compass_dirs: unknown bird id %d" % bird_id)
		return []
	if bird.get("type") != "compass":
		push_error(
			(
				"GridModel.valid_compass_dirs: bird %d is type '%s', not compass"
				% [bird_id, bird.get("type")]
			)
		)
		return []
	var out: Array = []
	for dir in [Directions.UP, Directions.RIGHT, Directions.DOWN, Directions.LEFT]:
		var scan := _scan_path(bird.get("row"), bird.get("col"), dir)
		if scan.get("valid", false):
			out.append(dir)
	return out


## R8 win + R9 deadlock (FR-008/FR-009, GDD §3.3, FSD §14/§17/§18). Called ONLY
## from the escape commit path — post-resolution, after the wave settles in
## logic time. Win is checked first; an empty board never reports deadlock.
## Blocked taps, restores, undo and restart NEVER call this (R4/R9: evaluation
## only after an escape resolves).
func is_deadlocked() -> bool:
	if _birds.is_empty():
		return false
	for b in _birds:
		if b.get("type") == "compass":
			if not valid_compass_dirs(b.get("id")).is_empty():
				return false
		elif has_valid_escape(b.get("id")):
			return false
	return true


# --- §3.9 Snapshot / undo / restart contract (FR-010/FR-011, TASK-025..027) ------


## Full pre-escape snapshot per the §3.9 contract: living set as
## (id, type, row, col, dir) tuples in ascending id order + the move counter.
## tiles/obstacles are EXCLUDED (immutable per level, GDD §3.9). Fresh value
## types every call — safe to hand to callers without aliasing.
func snapshot() -> Dictionary:
	var birds: Array = []
	for b in _birds:
		(
			birds
			. append(
				{
					"id": b.get("id"),
					"type": b.get("type"),
					"row": b.get("row"),
					"col": b.get("col"),
					"dir": b.get("dir"),
				}
			)
		)
	return {"birds": birds, "moves": _moves}


## Byte-exact restore (T13: state_key equality + all fields + moves). Rejects
## malformed snapshots with push_error and changes NOTHING (TDD §29 input
## validation; a rejected restore must never leave a half-built board).
# gdlint: disable=max-returns
func restore(snap: Dictionary) -> void:
	if not snap.has("birds") or not snap.has("moves"):
		push_error("GridModel.restore: malformed snapshot (missing birds/moves)")
		return
	if typeof(snap["moves"]) != TYPE_INT:
		push_error("GridModel.restore: snapshot moves must be an int")
		return
	var raw_birds = snap["birds"]
	if typeof(raw_birds) != TYPE_ARRAY:
		push_error("GridModel.restore: snapshot birds must be an Array")
		return
	var restored: Array[Dictionary] = []
	for raw in raw_birds:
		if typeof(raw) != TYPE_DICTIONARY:
			push_error("GridModel.restore: bird tuple must be a Dictionary")
			return
		if (
				not raw.has("id")
				or not raw.has("type")
				or not raw.has("row")
				or not raw.has("col")
				or not raw.has("dir")
			):
			push_error("GridModel.restore: bird tuple missing §3.9 fields")
			return
		if (
				typeof(raw["id"]) != TYPE_INT
				or typeof(raw["row"]) != TYPE_INT
				or typeof(raw["col"]) != TYPE_INT
				or typeof(raw["dir"]) != TYPE_INT
			):
			push_error("GridModel.restore: bird tuple int fields must be ints")
			return
		if typeof(raw["type"]) != TYPE_STRING:
			push_error("GridModel.restore: bird tuple type must be a String")
			return
		(
			restored
			. append(
				{
					"id": raw["id"],
					"type": raw["type"],
					"row": raw["row"],
					"col": raw["col"],
					"dir": raw["dir"],
				}
			)
		)
	# All-or-nothing: only replace live state once every tuple validated.
	_birds = restored
	_moves = snap["moves"]


## Immutable deep clone of the current snapshot for the solver worker
## (DEC-012, TDD §25 — value types only; crossing the thread boundary). The
## solver lands in Phase 3; the contract is provided now per TDD §29.
func export_snapshot() -> Dictionary:
	return snapshot().duplicate(true)


## Undo availability (FSD §19: button disabled at empty stack).
func can_undo() -> bool:
	return not _undo_stack.is_empty()


## Pops one snapshot and restores byte-exactly (FR-010/AC-U). Unlimited and
## free; returns false at an empty stack WITHOUT side effects (no phantom
## states, T14). Blocked taps never pushed, so they never consume a pop.
func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	var snap: Dictionary = _undo_stack.pop_back()
	restore(snap)
	return true


## Restores the loaded level state and clears the undo stack (FR-011/GDD §3.9).
## The initial snapshot was captured in _init, before any mutation.
func restart() -> void:
	restore(_initial)
	_undo_stack.clear()


# --- Internals ------------------------------------------------------------------


## Single commit path for every successful escape (R5 order + wave + end
## conditions, GDD §3.6/FSD §14): snapshot push → remove → moves+1 →
## bird_escaped → wave applied → rotation_applied → win/deadlock evaluation.
## `bird` must be a LIVE record (from _find_bird).
func _commit_escape(bird: Dictionary) -> void:
	var bird_id: int = bird.get("id")
	var escape_row: int = bird.get("row")
	var escape_col: int = bird.get("col")
	# §3.9/§19: pushed immediately before the escape mutates state.
	_undo_stack.append(snapshot())
	# R5 order: the bird is removed first, so its cell (the row/column wave
	# intersection) is empty when the wave applies (T05) and the escapee is
	# excluded from its own wave (GDD §3.4 ruling).
	_birds.erase(bird)
	_moves += 1
	bird_escaped.emit(bird_id)
	_apply_wave(escape_row, escape_col)
	# FSD §14 step 6: end conditions checked after the wave — win first,
	# then deadlock. This is the ONLY place R8/R9 signals are emitted.
	if _birds.is_empty():
		board_cleared.emit()
	elif is_deadlocked():
		deadlock_reached.emit()


## R6/R7 wave: every living bird sharing the escapee's row or column, in
## ascending id order (canonical determinism, GDD §3.6), rotated at most once
## per wave (GDD §3.4 defensive policy):
##   standard  +90° CW (+1)
##   double    +180° (+2) applied exactly once (R7, T09)
##   locked    skipped — direction unchanged (R7, T10)
##   compass   skipped — carries no direction (R7, T11)
## The wave payload [{id, from, to}] is emitted via rotation_applied ONLY when
## at least one bird actually rotated (empty wave = legal no-op, FR-008/T15);
## it is the single logic→presentation contract (GDD §3.6/TDD §13, TASK-024).
func _apply_wave(escape_row: int, escape_col: int) -> void:
	var wave: Array = []
	for b in _birds:
		if b.get("row") == escape_row or b.get("col") == escape_col:
			wave.append(b)
	wave.sort_custom(func(a, b): return a.get("id") < b.get("id"))
	var changes: Array = []
	for b in wave:
		var from_dir: int = b.get("dir")
		if not Directions.is_valid(from_dir):
			continue  # compass birds carry no direction (Post-MVP; waves ignore)
		var type: String = b.get("type")
		if type == "locked":
			continue  # R7: locked birds never rotate in waves (v1.1 content)
		var delta := 1
		if type == "double":
			delta = 2  # R7: double birds rotate +180° in one step (v1.2 content)
		var to_dir := Directions.rotate_cw(from_dir, delta)
		b["dir"] = to_dir
		changes.append({"id": b.get("id"), "from": from_dir, "to": to_dir})
	if not changes.is_empty():
		rotation_applied.emit(changes)


## Canonical state key (GDD §5.2 / FR-044 / TASK-019): living birds sorted by
## id as "id:DIR_CHAR;" — compass uses the 'X' sentinel. Identical states
## produce identical keys (solver memoization + test determinism).
func state_key() -> String:
	var out := ""
	for b in _birds:
		var dir: int = b.get("dir")
		var ch := Directions.COMPASS_CHAR
		if Directions.is_valid(dir):
			ch = Directions.to_char(dir)
		out += "%d:%s;" % [b.get("id"), ch]
	return out


# --- Internals ------------------------------------------------------------------


func _find_bird(bird_id: int) -> Dictionary:
	# Returns the LIVE record (internal mutation) or {} when unknown.
	for b in _birds:
		if b.get("id") == bird_id:
			return b
	return {}


func _is_blocked(row: int, col: int) -> bool:
	# R3: living birds and solid obstacles block; tiles never do (P1: no
	# one-way pass-direction semantics — that is Phase 2+ Post-MVP content).
	for b in _birds:
		if b.get("row") == row and b.get("col") == col:
			return true
	for o in _obstacles:
		if o.get("row") == row and o.get("col") == col:
			return true
	return false
