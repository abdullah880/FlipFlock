# gdlint: disable=max-public-methods
# test_gameplay_state.gd — Phase 2 GridModel suite (roadmap P2 / GDD M2).
# Covers TEST_PLAN T06–T11 (rotation waves incl. merged-but-flagged special
# types), T13–T14 (§3.9 snapshot/undo contract), T15 (R8 win), T16 (R9 deadlock
# as a reachable state, GDD §3.7 Example 3 pattern), T34 (row-only/column-only
# waves) plus the §3.9 contract audits (TASK-024..029 evidence).
#
# Direction ints per DATA_DICTIONARY §5: 0=U 1=R 2=D 3=L; CW = (+delta) mod 4;
# double uses delta 2. Entity JSON uses dir CHARS; compass carries no dir.
#
# NOTE (CR-017): DATA_DICTIONARY §24.4 illustrates "GDD §3.7 Example 1 after
# step 2" with bird 1 dir=3 (L); the R5/R6-derived value after bird 2's escape
# is dir=2 (D): one wave rotates a row survivor exactly +1. The tests below
# assert the rules-derived value; the doc example is flagged for ratification.

extends GutTest

const CANONICAL := {
	"version": 2,
	"id": "w1_04",
	"world": 1,
	"index": 4,
	"name": "First Flock",
	"grid": {"rows": 3, "cols": 3},
	"entities":
	[
		{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"},
		{"id": 2, "type": "standard", "row": 0, "col": 1, "dir": "D"},
		{"id": 3, "type": "standard", "row": 1, "col": 2, "dir": "U"},
		{"id": 4, "type": "standard", "row": 2, "col": 0, "dir": "L"},
	],
	"tiles": [],
	"obstacles": [],
	"meta":
	{
		"difficulty": 12,
		"band": "tutorial",
		"mechanicTags": ["standard"],
		"uniqueOrder": false,
		"authorNote": "Teaches row wave after the first escape (3.7 Example 1)",
	},
	"validation": {"solvable": true, "firstMoveBranching": 2, "forcedDepth": 0, "solverMs": 4},
}

const DIR_CHARS := ["U", "R", "D", "L"]

# --- Shared fixtures -------------------------------------------------------------


func _canonical_model() -> GridModel:
	var errs: Array = []
	var lvl := LevelData.parse(CANONICAL, errs)
	if lvl == null:
		assert_true(false, "canonical fixture must parse (errors: %s)" % str(errs))
		return null
	return GridModel.new(lvl)


## Builds a GridModel from explicit entities (dir as JSON char; omit "dir" for
## compass). Failures assert immediately so test lines stay focused.
func _board(
	entities: Array, tiles: Array = [], obstacles: Array = [], rows: int = 3, cols: int = 3
) -> GridModel:
	var d := CANONICAL.duplicate(true)
	d["id"] = "w1_09"
	d["index"] = 9
	d["grid"] = {"rows": rows, "cols": cols}
	d["entities"] = entities
	d["tiles"] = tiles
	d["obstacles"] = obstacles
	var errs: Array = []
	var lvl := LevelData.parse(d, errs)
	if lvl == null:
		assert_true(false, "board fixture must parse (errors: %s)" % str(errs))
		return null
	return GridModel.new(lvl)


## Records every model signal name into `order` (shared capture container —
## GDScript lambdas capture scalars by value, containers by reference).
func _watch(model: GridModel, order: Array) -> void:
	model.bird_escaped.connect(func(id): order.append("bird_escaped"))
	model.rotation_applied.connect(func(ch): order.append("rotation_applied"))
	model.move_failed.connect(func(id, at): order.append("move_failed"))
	model.board_cleared.connect(func(): order.append("board_cleared"))
	model.deadlock_reached.connect(func(): order.append("deadlock_reached"))


## Counts rotations/wins/deadlocks into `counts` (passed by reference).
func _count_signals(model: GridModel, counts: Dictionary) -> void:
	model.rotation_applied.connect(func(ch): counts["rotation"] += 1)
	model.board_cleared.connect(func(): counts["cleared"] += 1)
	model.deadlock_reached.connect(func(): counts["deadlock"] += 1)


# --- T06: row survivors rotate CW (full U→R→D→L→U map) --------------------------


func test_t06_row_survivors_rotate_cw_full_map() -> void:
	for from_dir in range(4):
		var model := _board(
				[
					{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": DIR_CHARS[from_dir]},
					{"id": 2, "type": "standard", "row": 0, "col": 1, "dir": "D"},
				],
				[],
				[],
					3,
					2
			)
		var cap := {"changes": []}
		model.rotation_applied.connect(func(ch): cap["changes"] = ch)
		assert_true(model.try_escape(2), "escapee at (0,1) facing D must be clear (row case)")
		assert_eq(model.get_bird(1).get("dir"), (from_dir + 1) % 4, "row survivor +90° CW")
		assert_eq(cap["changes"].size(), 1, "exactly one wave entry")
		assert_eq(
				cap["changes"][0],
				{"id": 1, "from": from_dir, "to": (from_dir + 1) % 4},
				"payload contract [{id, from, to}] (TASK-024)"
			)


func test_t06_row_waves_compose_across_successive_escapes() -> void:
	var model := _board(
			[
				{"id": 1, "type": "standard", "row": 1, "col": 0, "dir": "U"},
				{"id": 2, "type": "standard", "row": 1, "col": 1, "dir": "D"},
				{"id": 3, "type": "standard", "row": 1, "col": 2, "dir": "U"},
			]
		)
	var order: Array = []
	_watch(model, order)
	assert_true(model.try_escape(2), "first row escapee faces a clear column below")
	assert_eq(model.get_bird(1).get("dir"), Directions.RIGHT, "U→R after first wave")
	assert_eq(model.get_bird(3).get("dir"), Directions.RIGHT, "row mate also in wave (U→R)")
	# Escapee id 3 now faces R at col 2 — boundary-facing, still clear (FR-001).
	assert_true(model.try_escape(3), "wave-rotated bird escapes per R3 with its new facing")
	assert_eq(model.get_bird(1).get("dir"), Directions.DOWN, "R→D after second wave (composition)")
	assert_eq(order, ["bird_escaped", "rotation_applied", "bird_escaped", "rotation_applied"])


# --- T07: column survivors rotate CW ---------------------------------------------


func test_t07_column_survivors_rotate_cw_full_map() -> void:
	for from_dir in range(4):
		var model := _board(
				[
					{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": DIR_CHARS[from_dir]},
					{"id": 2, "type": "standard", "row": 1, "col": 0, "dir": "D"},
				],
				[],
				[],
					2,
					3
			)
		var cap := {"changes": []}
		model.rotation_applied.connect(func(ch): cap["changes"] = ch)
		assert_true(model.try_escape(2), "escapee at (1,0) facing D exits at the bottom edge")
		assert_eq(model.get_bird(1).get("dir"), (from_dir + 1) % 4, "column survivor +90° CW")
		assert_eq(cap["changes"].size(), 1, "exactly one wave entry (column case)")


def test_t07_column_waves_compose_across_successive_escapes() -> void:
	var model := _board(
			[
				{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "U"},
				{"id": 2, "type": "standard", "row": 1, "col": 0, "dir": "R"},
				{"id": 3, "type": "standard", "row": 2, "col": 0, "dir": "D"},
			]
		)
	assert_true(model.try_escape(2), "escapee at (1,0) facing R must be clear")
	assert_eq(model.get_bird(1).get("dir"), Directions.RIGHT, "U→R via column wave")
	assert_eq(model.get_bird(3).get("dir"), Directions.LEFT, "column mate rotated too (D→L)")
	# Bird 3 now faces L at col 0 — boundary-facing, clear.
	assert_true(model.try_escape(3), "second column escapee clear after its own wave rotation")
	assert_eq(model.get_bird(1).get("dir"), Directions.DOWN, "R→D via second column wave")


# --- T08: row+column wave sets are disjoint (base game) --------------------------


func test_t08_row_and_column_sets_disjoint() -> void:
	var model := _board(
			[
				{"id": 1, "type": "standard", "row": 1, "col": 1, "dir": "D"},
				{"id": 2, "type": "standard", "row": 1, "col": 0, "dir": "U"},
				{"id": 3, "type": "standard", "row": 0, "col": 1, "dir": "L"},
				{"id": 4, "type": "standard", "row": 0, "col": 0, "dir": "D"},
			]
		)
	var cap := {"changes": []}
	model.rotation_applied.connect(func(ch): cap["changes"] = ch)
	assert_true(model.try_escape(1), "center escapee faces a clear column below")
	assert_eq(cap["changes"].size(), 2, "row set {2} and column set {3} — corner bird 4 untouched")
	var ids: Array = []
	for entry in cap["changes"]:
		ids.append(entry["id"])
	assert_eq(ids, [2, 3], "ascending id order, each bird exactly once (GDD §3.4)")
	assert_eq(model.get_bird(4).get("dir"), Directions.DOWN, "corner bird outside both sets")


# --- T09: double bird in wave (flagged-off path) → +2 exactly once ----------------


func test_t09_double_bird_rotates_plus_two_once() -> void:
	var model := _board(
			[
				{"id": 1, "type": "standard", "row": 1, "col": 1, "dir": "D"},
				{"id": 2, "type": "double", "row": 1, "col": 0, "dir": "U"},
				{"id": 3, "type": "standard", "row": 0, "col": 1, "dir": "L"},
			]
		)
	var cap := {"changes": []}
	model.rotation_applied.connect(func(ch): cap["changes"] = ch)
	assert_true(model.try_escape(1), "escapee faces a clear column below")
	assert_eq(cap["changes"].size(), 2, "double + standard row/column survivors")
	assert_eq(
			cap["changes"][0],
			{"id": 2, "from": Directions.UP, "to": Directions.DOWN},
			"double bird rotates +180° in one payload entry (R7)"
		)
	assert_eq(
			model.get_bird(2).get("dir"), Directions.DOWN, "+2 applied EXACTLY once (twice = back to U)"
	)
	assert_eq(model.get_bird(3).get("dir"), Directions.UP, "standard survivor still +1 (L→U)")


# --- T10: locked bird in wave (flagged-off path) → direction unchanged -----------


func test_t10_locked_bird_skipped_in_wave() -> void:
	var model := _board(
			[
				{"id": 1, "type": "standard", "row": 1, "col": 1, "dir": "D"},
				{"id": 2, "type": "locked", "row": 1, "col": 0, "dir": "U"},
				{"id": 3, "type": "standard", "row": 0, "col": 1, "dir": "L"},
			]
		)
	var cap := {"changes": []}
	model.rotation_applied.connect(func(ch): cap["changes"] = ch)
	assert_true(model.try_escape(1), "escapee faces a clear column below")
	assert_eq(cap["changes"].size(), 1, "locked bird produces no payload entry (R7 skip)")
	assert_eq(cap["changes"][0]["id"], 3, "only the standard survivor rotated")
	assert_eq(model.get_bird(2).get("dir"), Directions.UP, "locked bird direction unchanged (T10)")
	assert_eq(model.state_key(), "2:U;3:U;", "state key reflects the skip")


# --- T11: compass — waves ignore it; swipe validates all 4 dirs -------------------


func test_t11_compass_wave_skip_and_dir_validation() -> void:
	var model := _board(
			[
				{"id": 1, "type": "compass", "row": 1, "col": 1},
				{"id": 2, "type": "standard", "row": 0, "col": 1, "dir": "D"},
				{"id": 3, "type": "standard", "row": 1, "col": 0, "dir": "U"},
				{"id": 4, "type": "compass", "row": 2, "col": 1},
			]
		)
	# U blocked by bird 2, D blocked by compass bird 4 (R1: any living bird blocks),
	# L blocked by bird 3, R clear to the boundary.
	assert_eq(
			model.valid_compass_dirs(1),
			[Directions.RIGHT],
			"exactly the unblocked direction is valid (T11)"
		)
	var failures: Array = []
	model.move_failed.connect(func(id, at): failures.append(at))
	assert_false(model.try_compass_escape(1, Directions.UP), "blocked swipe rejected")
	assert_eq(failures.size(), 1, "blocked swipe emits move_failed once")
	assert_eq(failures[0], Vector2i(0, 1), "blocked_at identifies the blocker cell")

	var order: Array = []
	_watch(model, order)
	var cap := {"changes": []}
	model.rotation_applied.connect(func(ch): cap["changes"] = ch)
	assert_true(model.try_compass_escape(1, Directions.RIGHT), "clear swipe escapes")
	assert_eq(
			order, ["bird_escaped", "rotation_applied"], "compass escape uses the commit contract"
	)
	assert_eq(model.moves(), 1, "compass escape counts as a move")
	assert_false(model.get_bird(4).is_empty(), "living compass bird untouched by the wave")
	assert_eq(cap["changes"].size(), 2, "row/col survivors rotate; BOTH compasses excluded")
	var ids: Array = []
	for entry in cap["changes"]:
		ids.append(entry["id"])
	assert_eq(ids, [2, 3], "escapee (id 1) and compass (id 4) never appear in the payload")
	assert_eq(model.state_key(), "2:L;3:R;4:X;", "compass keeps the 'X' sentinel (GDD §5.2)")


func test_t11_compass_api_rejects_misuse() -> void:
	var model := _board(
			[
				{"id": 1, "type": "compass", "row": 1, "col": 1},
				{"id": 2, "type": "standard", "row": 0, "col": 1, "dir": "D"},
			]
		)
	assert_eq(
			model.valid_compass_dirs(2), [], "non-compass bird has no compass dirs (push_error path)"
	)
	assert_false(
			model.try_compass_escape(2, Directions.UP), "compass escape on standard bird rejected"
	)
	assert_false(model.try_compass_escape(1, 9), "out-of-range direction rejected (TDD §29)")
	assert_false(
			model.try_compass_escape(1, Directions.UP), "blocked direction rejected (bird 2 above)"
	)
	assert_eq(model.moves(), 0, "rejected attempts change nothing (R4 inert)")
	assert_false(model.try_escape(1), "tap-escape on a compass bird has no facing direction")


# --- T13: snapshot/restore round-trip (§3.9) ---------------------------------------


func test_t13_snapshot_contract_and_restore_round_trip() -> void:
	var model := _canonical_model()
	assert_true(model.try_escape(2), "B escapes (Example 1)")
	var key1 := model.state_key()
	var snap := model.snapshot()

	assert_eq(snap.keys().size(), 2, "§3.9 snapshot carries exactly {birds, moves}")
	assert_true(snap.keys().has("birds") and snap.keys().has("moves"), "field names per §3.9")
	assert_eq(snap["moves"], 1, "snapshot records the move counter")
	assert_eq(snap["birds"].size(), 3, "escaped bird is not in the snapshot")
	for tuple in snap["birds"]:
		assert_eq(tuple.keys().size(), 5, "tuples are (id, type, row, col, dir)")
	assert_eq(
		snap["birds"][0],
		{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": Directions.DOWN},
		"bird 1 after B's wave (R6-derived; see CR-017 note in the header)"
	)

	assert_true(model.try_escape(3), "C escapes")
	var key2 := model.state_key()
	assert_true(key2 != key1, "second escape changed the board")
	model.restore(snap)
	assert_eq(model.state_key(), key1, "restore is byte-exact (state_key equality)")
	assert_eq(model.moves(), 1, "restore restores the move counter")
	assert_eq(model.all_birds(), snap["birds"], "all §3.9 fields restored identically")


def test_t13_undo_restores_byte_exact_previous_state() -> void:
	var model := _canonical_model()
	var key0 := model.state_key()
	var initial_birds := model.all_birds()
	assert_true(model.try_escape(2), "first escape")
	assert_true(model.can_undo(), "successful escape pushed a snapshot")
	assert_true(model.undo(), "undo pops and restores")
	assert_eq(model.state_key(), key0, "undo returns to the pre-escape state key")
	assert_eq(model.moves(), 0, "move counter restored")
	assert_eq(model.all_birds(), initial_birds, "living set, positions, dirs, types all restored")
	assert_false(model.can_undo(), "stack emptied by the pop (AC-U: popped exactly once)")


func test_t13_undo_is_unlimited_across_full_solution() -> void:
	var model := _canonical_model()
	var key0 := model.state_key()
	for bird_id in [2, 3, 4]:
		assert_true(model.try_escape(bird_id), "solution prefix escapes")
	assert_eq(model.moves(), 3, "three escapes")
	for expected_moves in [2, 1, 0]:
		assert_true(model.undo(), "unlimited undos (FR-010)")
		assert_eq(model.moves(), expected_moves, "stack unwinds move by move")
	assert_eq(model.state_key(), key0, "final undo restores the initial state exactly")
	assert_false(model.undo(), "stack exhausted")


# --- T14: empty stack; blocked taps push nothing -----------------------------------


func test_t14_empty_stack_undo_is_inert() -> void:
	var model := _canonical_model()
	var key0 := model.state_key()
	assert_false(model.can_undo(), "fresh attempt has an empty stack")
	assert_false(model.undo(), "undo on empty stack returns false")
	assert_eq(model.state_key(), key0, "failed undo changes nothing (no phantom states)")
	assert_eq(model.moves(), 0, "failed undo does not touch the move counter")


func test_t14_blocked_taps_push_nothing() -> void:
	var model := _canonical_model()
	var key0 := model.state_key()
	var escapes: Array = []
	model.bird_escaped.connect(func(id): escapes.append(id))
	# Bird 1 faces R with bird 2 immediately ahead — blocked (T03 board).
	assert_false(model.try_escape(1), "blocked tap")
	assert_eq(escapes.size(), 0, "blocked tap emits no bird_escaped")
	assert_false(model.can_undo(), "blocked tap pushes no snapshot (R4/AC-U)")

	assert_true(model.try_escape(2), "real escape")
	assert_true(model.can_undo(), "one snapshot on the stack")
	# Bird 1 now faces D with bird 4 two cells ahead — blocked again.
	assert_false(model.try_escape(1), "second blocked tap after an escape")
	assert_true(model.can_undo(), "blocked tap still pushes nothing")
	assert_true(model.undo(), "undo pops the single real snapshot")
	assert_eq(
			model.state_key(),
			key0,
			"pre-escape state restored — the blocked tap contributed no phantom snapshot"
		)
	assert_false(model.can_undo(), "stack popped exactly once")
	assert_false(model.undo(), "no second pop")


# --- T15: win at living count 0; empty wave no-op (R8) ------------------------------


func test_t15_win_fires_board_cleared_on_last_escape() -> void:
	var model := _canonical_model()
	var counts := {"rotation": 0, "cleared": 0, "deadlock": 0}
	_count_signals(model, counts)
	# GDD §3.7 Example 1 solution: B↓, C↑, D←, then A after its wave rotation.
	assert_true(model.try_escape(2), "B escapes")
	assert_eq(counts["rotation"], 1, "B's escape rotates A (row wave)")
	assert_true(model.try_escape(3), "C escapes")
	assert_eq(counts["rotation"], 1, "C's wave is empty — legal no-op, no signal")
	assert_eq(counts["cleared"], 0, "board not clear yet")
	assert_true(model.try_escape(4), "D escapes")
	assert_eq(counts["rotation"], 2, "D's column wave rotates A (D→L)")

	var order: Array = []
	_watch(model, order)
	assert_true(model.try_escape(1), "A escapes last after its wave rotation")
	assert_eq(model.living_count(), 0, "R8: living count reaches 0")
	assert_eq(order, ["bird_escaped", "board_cleared"], "win after removal; empty wave = no-op")
	assert_eq(counts["cleared"], 1, "board_cleared fired exactly once")
	assert_eq(counts["deadlock"], 0, "deadlock never fires on a win")
	assert_eq(counts["rotation"], 2, "the final wave over zero survivors emitted nothing")
	assert_eq(model.moves(), 4, "four escapes")
	assert_eq(model.state_key(), "", "empty board has the empty state key")


# --- T16: deadlock as a reachable state (R9, GDD §3.7 Example 3 pattern) -----------


## Facing pair + one escape: the escape leaves the pair deadlocked mid-level.
func _deadlock_board() -> GridModel:
	return _board(
			[
				{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"},
				{"id": 2, "type": "standard", "row": 0, "col": 2, "dir": "L"},
				{"id": 3, "type": "standard", "row": 2, "col": 1, "dir": "U"},
			]
		)


func test_t16_escape_into_facing_pair_fires_deadlock() -> void:
	var model := _deadlock_board()
	var key0 := model.state_key()
	assert_false(model.is_deadlocked(), "initial state playable (bird 3 can escape)")
	var counts := {"rotation": 0, "cleared": 0, "deadlock": 0}
	_count_signals(model, counts)
	var order: Array = []
	_watch(model, order)

	assert_true(model.try_escape(3), "bird 3 escapes; wave over row 2/col 1 hits nobody")
	assert_eq(order, ["bird_escaped", "deadlock_reached"], "R9 evaluated post-resolution only")
	assert_true(model.is_deadlocked(), "facing pair: neither bird has a clear path")
	assert_eq(counts["deadlock"], 1, "deadlock_reached fired once")
	assert_eq(counts["cleared"], 0, "non-empty board is not a win")
	assert_eq(model.living_count(), 2, "two birds remain stuck")

	# Blocked taps on the deadlocked board never re-evaluate R9 (R4 inert).
	assert_false(model.try_escape(1), "bird 1 blocked by bird 2")
	assert_eq(counts["deadlock"], 1, "blocked tap does not re-fire deadlock")
	var snap_dead := model.snapshot()

	# Undo restores the playable pre-escape state (Example 3 recovery).
	assert_true(model.undo(), "undo pops the deadlocked state")
	assert_eq(model.state_key(), key0, "recovery is byte-exact")
	assert_false(model.is_deadlocked(), "recovered state is playable")
	assert_eq(counts["deadlock"], 1, "undo never re-emits R9")

	# Manual restore into a deadlocked state emits nothing (evaluation is
	# commit-path only — GDD §3.3 R9, FSD §18 "detection informs").
	model.restore(snap_dead)
	assert_true(model.is_deadlocked(), "board is deadlocked again")
	assert_eq(counts["deadlock"], 1, "restore does not emit deadlock_reached")


func test_t16_reaching_deadlock_twice_and_restart_recovery() -> void:
	var model := _deadlock_board()
	var key0 := model.state_key()
	var counts := {"rotation": 0, "cleared": 0, "deadlock": 0}
	_count_signals(model, counts)
	assert_true(model.try_escape(3), "first entry into deadlock")
	assert_true(model.undo(), "recover")
	assert_true(model.try_escape(3), "reaching deadlock is allowed play (FSD §18)")
	assert_eq(counts["deadlock"], 2, "deadlock fires on every qualifying resolution")
	assert_true(model.can_undo(), "stack holds the pre-deadlock snapshot")

	model.restart()
	assert_eq(model.state_key(), key0, "restart restores the initial state (FR-011)")
	assert_eq(model.moves(), 0, "restart resets the move counter")
	assert_false(model.can_undo(), "restart clears the undo stack")
	assert_false(model.is_deadlocked(), "initial state is playable again")


# --- T34: full-row/full-column escapes → column-only / row-only waves ---------------


func test_t34_column_only_and_row_only_waves() -> void:
	# Column-only: escapee is the only bird in its row (T34 column case).
	var col_model := _board(
			[
				{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "U"},
				{"id": 2, "type": "standard", "row": 1, "col": 0, "dir": "L"},
				{"id": 3, "type": "standard", "row": 2, "col": 0, "dir": "L"},
			]
		)
	var col_cap := {"changes": []}
	col_model.rotation_applied.connect(func(ch): col_cap["changes"] = ch)
	assert_true(col_model.try_escape(1), "top bird faces the boundary")
	assert_eq(col_cap["changes"].size(), 2, "column-only wave fires for both column mates")
	assert_eq(col_model.get_bird(2).get("dir"), Directions.UP, "L→U")
	assert_eq(col_model.get_bird(3).get("dir"), Directions.UP, "L→U")

	# Row-only: escapee is the only bird in its column (T34 row case).
	var row_model := _board(
			[
				{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "U"},
				{"id": 2, "type": "standard", "row": 0, "col": 1, "dir": "L"},
				{"id": 3, "type": "standard", "row": 0, "col": 2, "dir": "L"},
			]
		)
	var row_cap := {"changes": []}
	row_model.rotation_applied.connect(func(ch): row_cap["changes"] = ch)
	assert_true(row_model.try_escape(1), "top bird faces the boundary")
	assert_eq(row_cap["changes"].size(), 2, "row-only wave fires for both row mates")
	assert_eq(row_model.get_bird(2).get("dir"), Directions.UP, "L→U")
	assert_eq(row_model.get_bird(3).get("dir"), Directions.UP, "L→U")


# --- §3.9 contract audits -----------------------------------------------------------


func test_snapshot_excludes_tiles_and_obstacles() -> void:
	var model := _board(
			[
				{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"},
				{"id": 2, "type": "standard", "row": 2, "col": 2, "dir": "L"},
			],
			[{"kind": "one_way", "row": 0, "col": 2, "dir": "U"}],
			[{"kind": "solid", "row": 1, "col": 1}]
		)
	var snap := model.snapshot()
	assert_false(snap.has("tiles"), "tiles are immutable per level — excluded (GDD §3.9)")
	assert_false(snap.has("obstacles"), "obstacles are immutable per level — excluded")
	assert_eq(model.tiles().size(), 1, "immutable data still readable on the model")
	assert_eq(model.obstacles().size(), 1, "obstacles still readable on the model")


func test_export_snapshot_is_immutable_deep_clone() -> void:
	var model := _canonical_model()
	assert_true(model.try_escape(2), "first escape")
	var before := model.snapshot()
	var exported := model.export_snapshot()
	var second := model.export_snapshot()
	assert_eq(str(exported), str(before), "export equals the state at export time")
	assert_eq(str(second), str(before), "two exports of one state are equal")
	exported["birds"].append({"id": 9, "type": "standard", "row": 0, "col": 0, "dir": 0})
	exported["moves"] = 99
	assert_eq(str(second), str(before), "mutating one clone never touches its sibling (deep clone)")
	assert_eq(str(model.snapshot()), str(before), "mutating the export never touches the model")
	assert_eq(model.moves(), 1, "move counter untouched through the clone")
	assert_true(model.try_escape(3), "second escape")
	assert_eq(str(second), str(before), "the frozen clone stays unchanged while the model advances")
	assert_true(str(model.snapshot()) != str(before), "the live model advanced past the clone")


func test_restore_rejects_malformed_snapshots_without_side_effects() -> void:
	var model := _canonical_model()
	assert_true(model.try_escape(2), "one escape")
	var key := model.state_key()
	for bad in [
			{},
			{"birds": "not-an-array", "moves": 0},
			{"birds": [], "moves": 1.5},
			{"birds": [{"id": 1, "type": "standard", "row": 0, "col": 0}], "moves": 0}
		]:
		model.restore(bad)
		assert_eq(model.state_key(), key, "malformed snapshot rejected; state unchanged")
		assert_eq(model.moves(), 1, "malformed restore never touches moves")


func test_restart_restores_initial_state_at_any_point() -> void:
	var model := _canonical_model()
	var key0 := model.state_key()
	model.restart()
	assert_eq(model.state_key(), key0, "restart at zero moves is a no-op restore")
	assert_false(model.can_undo(), "stack empty at restart")
	for bird_id in [2, 3]:
		assert_true(model.try_escape(bird_id), "two escapes")
	model.restart()
	assert_eq(model.state_key(), key0, "restart mid-attempt restores the initial state (FR-011)")
	assert_eq(model.moves(), 0, "moves reset")
	assert_false(model.can_undo(), "restart clears the undo stack (GDD §3.9)")
