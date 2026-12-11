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
# Phase 2 lands (roadmap P2 — NOT implemented here, by phase discipline):
#   R7 special-type wave policy (locked skip / double +2 once / compass skip —
#      T09–T11), snapshots + undo (T13–T14), R8 win + R9 deadlock evaluation
#      and their signal emissions (T15–T16). Until then GridModel rotates all
#      living wave birds uniformly — correct for the standard-only MVP content
#      class (no published level uses special types; they are Post-MVP content
#      behind flags, GDD §18).
#
# Pure RefCounted — no SceneTree references; constructible headless (TDD §3).
# Signals per TDD §28 (normative contract). Threading: main thread only (§25).

class_name GridModel
extends RefCounted

signal bird_escaped(bird_id: int)
signal rotation_applied(changes: Array)  # [{id: int, from: int, to: int}]
signal move_failed(bird_id: int, blocked_at: Vector2i)
signal board_cleared  # R8 — emission logic lands Phase 2 (TASK-028)
signal deadlock_reached  # R9 — emission logic lands Phase 2 (TASK-029)

var _rows: int = 0
var _cols: int = 0
var _birds: Array[Dictionary] = []  # living; ascending id; {id, type, row, col, dir}
var _tiles: Array[Dictionary] = []
var _obstacles: Array[Dictionary] = []
var _moves: int = 0
var _initial_count: int = 0


func _init(level: LevelData) -> void:
	_rows = level.rows
	_cols = level.cols
	_tiles = level.tiles.duplicate(true)
	_obstacles = level.obstacles.duplicate(true)
	for e in level.entities:
		_birds.append(e.duplicate(true))
	_birds.sort_custom(func(a, b): return a.get("id") < b.get("id"))
	_initial_count = _birds.size()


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
	var step := Directions.step(dir)
	var r: int = bird.get("row") + step.x
	var c: int = bird.get("col") + step.y
	while r >= 0 and r < _rows and c >= 0 and c < _cols:
		if _is_blocked(r, c):
			return {"valid": false, "blocked_at": Vector2i(r, c)}
		r += step.x
		c += step.y
	return {"valid": true, "blocked_at": Vector2i(-1, -1)}


func has_valid_escape(bird_id: int) -> bool:
	return is_valid_escape(bird_id).get("valid", false)


## Attempts an escape (R2/R3 validate, R5 commit, GDD §3.6, FSD §14).
## On success: removal BEFORE rotation, moves += 1, wave applied atomically,
## bird_escaped then rotation_applied emitted. Returns true.
## On a blocked path (R4): NOTHING changes — move_failed(bird_id, blocked_at)
## emitted, returns false. No snapshot, no rotation, no move increment.
func try_escape(bird_id: int) -> bool:
	var check := is_valid_escape(bird_id)
	if not check.get("valid", false):
		move_failed.emit(bird_id, check.get("blocked_at"))
		return false
	var bird: Dictionary = _find_bird(bird_id)
	var escape_row: int = bird.get("row")
	var escape_col: int = bird.get("col")
	# R5 order: the bird is removed first, so its cell (the row/column wave
	# intersection) is empty when the wave applies (T05) and the escapee is
	# excluded from its own wave (GDD §3.4 ruling).
	_birds.erase(bird)
	_moves += 1
	bird_escaped.emit(bird_id)
	# Basic R6 wave (MVP standard content): row ∪ column survivors, ascending id
	# (canonical determinism order, GDD §3.6); +90° CW each, exactly once.
	var changes: Array = []
	var wave: Array = []
	for b in _birds:
		if b.get("row") == escape_row or b.get("col") == escape_col:
			wave.append(b)
	wave.sort_custom(func(a, b): return a.get("id") < b.get("id"))
	for b in wave:
		var from_dir: int = b.get("dir")
		if not Directions.is_valid(from_dir):
			continue  # compass birds carry no direction (Post-MVP; skip rotation)
		var to_dir := Directions.rotate_cw(from_dir, 1)
		b["dir"] = to_dir
		changes.append({"id": b.get("id"), "from": from_dir, "to": to_dir})
	if not changes.is_empty():
		rotation_applied.emit(changes)
	return true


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
