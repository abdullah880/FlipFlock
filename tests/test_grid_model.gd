# gdlint: disable=max-public-methods
# test_grid_model.gd — Phase 1 suite (roadmap P1 / GDD milestone M1).
# Covers TEST_PLAN T01–T05 plus the Phase 1 companion verifications:
#   TASK-013 strict schema negatives (DATA_DICTIONARY §10/§22)
#   TASK-014 LevelManager registry + E-003 + sequential unlock (GDD §9.1)
#   TASK-021 rescued/moves HUD identity (FR-012)
#   M1 exit criterion: board view displays any level JSON (roadmap §6 P1)
#   TASK-011/012 module dependency + single-rules-home audits (TDD §12)
#
# Naming note: TEST_PLAN §6 says "grid_model_test.gd" but the GUT harness
# requires the test_ prefix (.gutconfig.json; precedent: test_foundation.gd).
#
# Canonical fixture: DATA_DICTIONARY §24.1 (GDD §13.2) — the 3x3 "First Flock"
# example. All boards below are built from it or from explicit layouts.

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

const FIXTURE_ROOT := "user://p1_lm_fixtures"

# --- Shared fixtures -------------------------------------------------------------


func _parse_canonical() -> LevelData:
	var errs: Array = []
	var lvl := LevelData.parse(CANONICAL, errs)
	if lvl == null:
		assert_true(false, "canonical example must parse (errors: %s)" % str(errs))
	return lvl


func _model_canonical() -> GridModel:
	return GridModel.new(_parse_canonical())


func _canon_copy() -> Dictionary:
	return CANONICAL.duplicate(true)


func _level_dict(id: String, world: int, index: int) -> Dictionary:
	var d := _canon_copy()
	d["id"] = id
	d["world"] = world
	d["index"] = index
	d["name"] = "Fixture %s" % id
	return d


## Parses `d` and asserts it is rejected with E-002-class errors.
func _expect_rejected(d: Dictionary, why: String) -> void:
	var errs: Array = []
	var lvl := LevelData.parse(d, errs)
	assert_null(lvl, why)
	assert_false(errs.is_empty(), "expected validation errors: %s" % why)
	if not errs.is_empty():
		var first: String = str(errs[0])
		assert_true(first.begins_with("E-002"), "must be an E-002 schema error: %s" % first)


## Builds a fresh level dict with arbitrary grid and entities for path tests.
func _board_dict(
	entities: Array, tiles: Array = [], obstacles: Array = [], rows: int = 3, cols: int = 3
) -> Dictionary:
	var d := _canon_copy()
	d["id"] = "w1_09"
	d["index"] = 9
	d["grid"] = {"rows": rows, "cols": cols}
	d["entities"] = entities
	d["tiles"] = tiles
	d["obstacles"] = obstacles
	return d


func _parse_board(
	entities: Array, tiles: Array = [], obstacles: Array = [], rows: int = 3, cols: int = 3
) -> LevelData:
	var errs: Array = []
	var lvl := LevelData.parse(_board_dict(entities, tiles, obstacles, rows, cols), errs)
	if lvl == null:
		assert_true(false, "board fixture must parse (errors: %s)" % str(errs))
	return lvl


## Records signal emissions in arrival order.
func _tap_signals(model: GridModel, order: Array) -> void:
	order.clear()
	model.bird_escaped.connect(func(id): order.append("bird_escaped"), CONNECT_ONE_SHOT)
	model.rotation_applied.connect(func(ch): order.append("rotation_applied"), CONNECT_ONE_SHOT)
	model.move_failed.connect(func(id, at): order.append("move_failed"), CONNECT_ONE_SHOT)


# --- T01: load 3x3 example (GDD §13.2 / DATA_DICTIONARY §24.1) ---------------------


func test_t01_leveldata_parses_canonical_example() -> void:
	var lvl := _parse_canonical()
	assert_eq(lvl.id, "w1_04")
	assert_eq(lvl.world, 1)
	assert_eq(lvl.index, 4)
	assert_eq(lvl.name, "First Flock")
	assert_eq(lvl.rows, 3)
	assert_eq(lvl.cols, 3)
	assert_eq(lvl.entities.size(), 4)
	assert_eq(lvl.meta.get("difficulty"), 12)
	assert_eq(lvl.meta.get("band"), "tutorial")
	assert_eq(lvl.meta.get("mechanicTags"), ["standard"])
	assert_eq(lvl.meta.get("uniqueOrder"), false)
	assert_eq(lvl.validation.get("solvable"), true)
	# Runtime direction encoding is the int enum (DATA_DICTIONARY §5).
	assert_eq(lvl.entities[0].get("dir"), Directions.RIGHT)
	assert_eq(lvl.entities[1].get("dir"), Directions.DOWN)
	assert_eq(lvl.entities[2].get("dir"), Directions.UP)
	assert_eq(lvl.entities[3].get("dir"), Directions.LEFT)
	# Canonical scan order: ascending id (DATA_DICTIONARY §2).
	for i in range(lvl.entities.size()):
		assert_eq(lvl.entities[i].get("id"), i + 1)


func test_t01_grid_model_loads_positions_and_directions() -> void:
	var model := _model_canonical()
	assert_eq(model.rows(), 3)
	assert_eq(model.cols(), 3)
	assert_eq(model.living_count(), 4)
	assert_eq(model.total_birds(), 4)
	assert_eq(model.get_bird(1).get("row"), 0)
	assert_eq(model.get_bird(1).get("col"), 0)
	assert_eq(model.get_bird(1).get("dir"), Directions.RIGHT)
	assert_eq(model.get_bird(2).get("row"), 0)
	assert_eq(model.get_bird(2).get("col"), 1)
	assert_eq(model.get_bird(2).get("dir"), Directions.DOWN)
	assert_eq(model.get_bird(3).get("row"), 1)
	assert_eq(model.get_bird(3).get("col"), 2)
	assert_eq(model.get_bird(3).get("dir"), Directions.UP)
	assert_eq(model.get_bird(4).get("row"), 2)
	assert_eq(model.get_bird(4).get("col"), 0)
	assert_eq(model.get_bird(4).get("dir"), Directions.LEFT)
	# R1 occupancy queries.
	assert_eq(model.bird_at(0, 0).get("id"), 1)
	assert_eq(model.bird_at(1, 2).get("id"), 3)
	assert_true(model.bird_at(1, 1).is_empty())
	assert_true(model.is_cell_occupied(2, 0))
	assert_false(model.is_cell_occupied(2, 2))
	# Canonical state key (GDD §5.2 / FR-044).
	assert_eq(model.state_key(), "1:R;2:D;3:U;4:L;")
	# FR-013: unknown bird queries fail closed (TDD §29 input validation).
	assert_true(model.get_bird(99).is_empty())


func test_t01_rescued_hud_identity() -> void:
	# FR-012 / TASK-021: "Rescued X / N" derives from living count; identity
	# moves == total - living == rescued at all times.
	var model := _model_canonical()
	assert_eq(model.rescued_count(), 0)
	assert_eq(model.moves(), 0)
	assert_eq(model.moves(), model.total_birds() - model.living_count())
	assert_eq(BoardView.hud_text(model), "Rescued 0 / 4")
	assert_true(model.try_escape(2))  # bird 2 (0,1) faces DOWN; path (1,1),(2,1) clear
	assert_eq(model.rescued_count(), 1)
	assert_eq(model.moves(), 1)
	assert_eq(model.moves(), model.total_birds() - model.living_count())
	assert_eq(BoardView.hud_text(model), "Rescued 1 / 4")


# --- T02: boundary-facing bird is trivially clear (FR-001) -------------------------


func test_t02_boundary_facing_bird_is_trivially_clear() -> void:
	var model := _model_canonical()
	# Bird 4 (2,0) faces LEFT: the cell after it is outside the grid — the scan
	# covers zero cells, so it is trivially clear (FR-001 / FSD §13).
	var check := model.is_valid_escape(4)
	assert_true(check.get("valid"))
	assert_eq(check.get("blocked_at"), Vector2i(-1, -1))
	assert_true(model.has_valid_escape(4))
	# Bird 1 (0,0) faces RIGHT into bird 2 — the negative control for this board.
	assert_false(model.has_valid_escape(1))


func test_t02_boundary_escape_commits_and_rotates_column() -> void:
	var model := _model_canonical()
	# (2,0) faces LEFT: empty row-2 wave; col-0 wave hits bird 1 only.
	assert_true(model.try_escape(4))
	assert_eq(model.moves(), 1)
	assert_eq(model.living_count(), 3)
	assert_true(model.bird_at(2, 0).is_empty())
	# Bird 1 sat in the escapee's column (col 0): R -> D.
	assert_eq(model.get_bird(1).get("dir"), Directions.DOWN)
	assert_eq(model.state_key(), "1:D;2:D;3:U;")


# --- T03: blocker immediately ahead (FR-004) ----------------------------------------


func test_t03_blocker_immediately_ahead_reports_cell() -> void:
	var model := _model_canonical()
	# Bird 1 (0,0) faces RIGHT; bird 2 occupies the very next cell.
	var check := model.is_valid_escape(1)
	assert_false(check.get("valid"))
	assert_eq(check.get("blocked_at"), Vector2i(0, 1))
	assert_false(model.has_valid_escape(1))


func test_t03_blocked_attempt_is_inert_and_emits_move_failed() -> void:
	var model := _model_canonical()
	# Lambdas capture locals BY VALUE in GDScript; mutable capture state must be
	# a container (reference) — see _tap_signals for the same pattern.
	var capture := {
		"failed_id": -1, "failed_at": Vector2i(-9, -9), "escaped": false, "rotated": false
	}
	var order: Array = []
	model.move_failed.connect(func(id, at): order.append("move_failed"))
	model.bird_escaped.connect(func(id): capture.escaped = true)
	model.rotation_applied.connect(func(ch): capture.rotated = true)
	model.move_failed.connect(
		func(id, at):
			capture.failed_id = id
			capture.failed_at = at
	)
	assert_false(model.try_escape(1))
	# R4: NOTHING changes — no move, no removal, no rotation, no wave.
	assert_eq(model.moves(), 0)
	assert_eq(model.living_count(), 4)
	assert_eq(model.state_key(), "1:R;2:D;3:U;4:L;")
	assert_eq(capture.failed_id, 1)
	assert_eq(capture.failed_at, Vector2i(0, 1))
	assert_false(capture.escaped)
	assert_false(capture.rotated)
	assert_eq(order, ["move_failed"])
	# Retry is instant and still inert (FSD §16).
	assert_false(model.try_escape(1))
	assert_eq(model.moves(), 0)


func test_t03_obstacle_blocker_immediately_ahead() -> void:
	var lvl := _parse_board(
		[{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"}],
		[],
		[{"row": 0, "col": 1, "kind": "solid"}]
	)
	var model := GridModel.new(lvl)
	var check := model.is_valid_escape(1)
	assert_false(check.get("valid"))
	assert_eq(check.get("blocked_at"), Vector2i(0, 1))
	assert_true(model.is_cell_occupied(0, 1))


# --- T04: blocker several cells ahead; full path scanned (FR-004) -------------------


func test_t04_distant_bird_blocker_reports_far_cell() -> void:
	# 4x4: bird 1 (1,1) faces RIGHT; (1,2) is free; bird 2 blocks at (1,3).
	var lvl := _parse_board(
		[
			{"id": 1, "type": "standard", "row": 1, "col": 1, "dir": "R"},
			{"id": 2, "type": "standard", "row": 1, "col": 3, "dir": "L"},
		],
		[],
		[],
		4,
		4
	)
	var model := GridModel.new(lvl)
	var check := model.is_valid_escape(1)
	assert_false(check.get("valid"))
	# The FIRST blocker along the path is reported — not the free cell before it,
	# not the boundary.
	assert_eq(check.get("blocked_at"), Vector2i(1, 3))


func test_t04_first_blocker_not_the_last() -> void:
	# Blockers at (0,1) AND (0,3) on a 4x4 board: the near one is reported.
	var lvl := _parse_board(
		[
			{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"},
			{"id": 2, "type": "standard", "row": 0, "col": 1, "dir": "L"},
			{"id": 3, "type": "standard", "row": 0, "col": 3, "dir": "L"},
		],
		[],
		[],
		4,
		4
	)
	var model := GridModel.new(lvl)
	assert_eq(model.is_valid_escape(1).get("blocked_at"), Vector2i(0, 1))


func test_t04_full_path_to_boundary_is_clear_when_unblocked() -> void:
	var model := _model_canonical()
	# Bird 2 (0,1) faces DOWN: (1,1) and (2,1) both free — the whole path to the
	# boundary scans clean (multi-cell scan; complement of the blocker cases).
	var check := model.is_valid_escape(2)
	assert_true(check.get("valid"))
	assert_eq(check.get("blocked_at"), Vector2i(-1, -1))
	# Bird 3 (1,2) faces UP: (0,2) free, then boundary.
	assert_true(model.has_valid_escape(3))


# --- T05: removal before rotation (FR-005) -------------------------------------------


func test_t05_removal_before_rotation_row_wave() -> void:
	var model := _model_canonical()
	var order: Array = []
	_tap_signals(model, order)
	assert_true(model.try_escape(2))  # (0,1) faces DOWN; path (1,1),(2,1) clear
	# The escapee's cell — the row/column wave intersection — is empty when the
	# wave applies (removal happened first: T05 / R5 guarantee).
	assert_true(model.bird_at(0, 1).is_empty())
	# Row-0 survivor rotated CW exactly once; col-1 wave is empty (bird 2 was its
	# only member and is gone); birds 3 and 4 untouched.
	assert_eq(model.get_bird(1).get("dir"), Directions.DOWN)
	assert_eq(model.get_bird(3).get("dir"), Directions.UP)
	assert_eq(model.get_bird(4).get("dir"), Directions.LEFT)
	assert_eq(model.moves(), 1)
	assert_eq(model.living_count(), 3)
	assert_eq(model.state_key(), "1:D;3:U;4:L;")
	# Signal order: bird_escaped before rotation_applied (commit sequence).
	assert_eq(order, ["bird_escaped", "rotation_applied"])


func test_t05_removal_before_rotation_row_and_column_wave() -> void:
	# Escapee at the center; survivors in BOTH its row and its column.
	var lvl := _parse_board(
		[
			{"id": 1, "type": "standard", "row": 1, "col": 1, "dir": "D"},
			{"id": 2, "type": "standard", "row": 1, "col": 0, "dir": "U"},
			{"id": 3, "type": "standard", "row": 0, "col": 1, "dir": "R"},
			{"id": 4, "type": "standard", "row": 2, "col": 2, "dir": "L"},
		]
	)
	var model := GridModel.new(lvl)
	# Capture state must be a container (lambdas capture scalars by value).
	var capture := {"payload": []}
	model.rotation_applied.connect(func(ch): capture.payload = ch)
	assert_true(model.try_escape(1))  # (1,1) faces DOWN; (2,1) clear
	# Intersection cell (1,1) empty at wave-apply time.
	assert_true(model.bird_at(1, 1).is_empty())
	# Row-1 survivor (id 2) and col-1 survivor (id 3) each rotated exactly once;
	# id 4 (2,2) is in neither set and is untouched.
	assert_eq(model.get_bird(2).get("dir"), Directions.RIGHT)
	assert_eq(model.get_bird(3).get("dir"), Directions.DOWN)
	assert_eq(model.get_bird(4).get("dir"), Directions.LEFT)
	assert_eq(model.state_key(), "2:R;3:D;4:L;")
	# Payload contract: [{id, from, to}] in ascending id order (TDD §28).
	var payload: Array = capture.payload
	assert_eq(payload.size(), 2)
	assert_eq(payload[0].get("id"), 2)
	assert_eq(payload[0].get("from"), Directions.UP)
	assert_eq(payload[0].get("to"), Directions.RIGHT)
	assert_eq(payload[1].get("id"), 3)
	assert_eq(payload[1].get("from"), Directions.RIGHT)
	assert_eq(payload[1].get("to"), Directions.DOWN)
	assert_eq(model.moves(), 1)


func test_t05_blocked_tap_pushes_no_wave_or_escape() -> void:
	var model := _model_canonical()
	var order: Array = []
	_tap_signals(model, order)
	assert_false(model.try_escape(1))  # blocked by bird 2 at (0,1)
	assert_eq(order, ["move_failed"])
	assert_eq(model.state_key(), "1:R;2:D;3:U;4:L;")


# --- TASK-013: strict schema negatives (DATA_DICTIONARY §10/§22) ---------------------


func test_schema_unknown_top_level_field_rejected() -> void:
	var d := _canon_copy()
	d["difficulty_rating"] = 5
	_expect_rejected(d, "unknown top-level field must be an E-002 error (strict mode)")


func test_schema_unknown_entity_field_rejected() -> void:
	var d := _canon_copy()
	d["entities"][0]["facing"] = "R"
	_expect_rejected(d, "unknown entity field must be an E-002 error")


func test_schema_unknown_meta_field_rejected() -> void:
	var d := _canon_copy()
	d["meta"]["stars"] = 3
	_expect_rejected(d, "unknown meta field must be an E-002 error")


func test_schema_wrong_version_rejected() -> void:
	var d := _canon_copy()
	d["version"] = 3
	_expect_rejected(d, "version must be exactly 2")


func test_schema_bad_level_ids_rejected() -> void:
	for bad_id in ["w9_01", "w1_16", "w1_0", "w1_010", "w01_04", "x1_04", "w1_4x", "w1"]:
		var d := _canon_copy()
		d["id"] = bad_id
		_expect_rejected(d, "id '%s' must be rejected" % bad_id)


func test_schema_id_world_index_consistency_enforced() -> void:
	var d := _canon_copy()
	d["world"] = 2  # id says world 1
	_expect_rejected(d, "world field must match the id")
	var d2 := _canon_copy()
	d2["index"] = 5  # id says index 4
	_expect_rejected(d2, "index field must match the id")


func test_schema_zero_padded_and_plain_ids_both_accepted() -> void:
	# CR-015: GDD examples use "w1_04" (§24.1); §10.1 schema pattern is unpadded.
	# Both forms parse; world/index normalize to the same ints.
	assert_eq(LevelData.parse_level_id("w1_04"), {"world": 1, "index": 4})
	assert_eq(LevelData.parse_level_id("w1_4"), {"world": 1, "index": 4})
	assert_eq(LevelData.parse_level_id("w8_15"), {"world": 8, "index": 15})
	var d := _canon_copy()
	d["id"] = "w1_4"  # index field is already 4 — consistent
	var errs: Array = []
	assert_not_null(LevelData.parse(d, errs))
	assert_eq(errs.size(), 0)


func test_schema_grid_bounds_rejected() -> void:
	for pair in [[1, 3], [9, 3], [3, 1], [3, 9]]:
		var rows: int = pair[0]
		var cols: int = pair[1]
		var d := _canon_copy()
		d["grid"] = {"rows": rows, "cols": cols}
		_expect_rejected(d, "grid %dx%d must be rejected (bounds 2-8)" % [rows, cols])
	# 2x2 is the schema minimum (DATA_DICTIONARY §4) — a valid minimal board.
	var min_board := _parse_board(
		[{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"}], [], [], 2, 2
	)
	assert_eq(min_board.rows, 2)
	assert_eq(min_board.cols, 2)


func test_schema_entity_count_and_ids_rejected() -> void:
	var d0 := _canon_copy()
	d0["entities"] = []
	_expect_rejected(d0, "zero entities must be rejected")
	var d15 := _canon_copy()
	d15["entities"] = []
	for i in range(15):
		d15["entities"].append(
			{"id": i + 1, "type": "standard", "row": i % 3, "col": (i / 3) % 3, "dir": "R"}
		)
	_expect_rejected(d15, "more than 14 entities must be rejected")
	var ddup := _canon_copy()
	ddup["entities"][1]["id"] = 1  # duplicate id with bird 1
	_expect_rejected(ddup, "duplicate entity ids must be rejected")
	var dcell := _canon_copy()
	dcell["entities"][1]["row"] = 0
	dcell["entities"][1]["col"] = 0  # same cell as bird 1
	_expect_rejected(dcell, "two birds on one cell must be rejected")
	var dbad := _canon_copy()
	dbad["entities"][0]["id"] = 0
	_expect_rejected(dbad, "entity id must be >= 1")
	var doob := _canon_copy()
	doob["entities"][0]["row"] = 3  # rows=3 -> valid 0..2
	_expect_rejected(doob, "row out of bounds must be rejected")


func test_schema_dir_presence_rules() -> void:
	var dmissing := _canon_copy()
	dmissing["entities"][0].erase("dir")
	_expect_rejected(dmissing, "standard bird without dir must be rejected")
	var dnull := _canon_copy()
	dnull["entities"][0]["dir"] = null
	_expect_rejected(dnull, "standard bird with null dir must be rejected")
	var dbadchar := _canon_copy()
	dbadchar["entities"][0]["dir"] = "X"
	_expect_rejected(dbadchar, "dir must be U/R/D/L only")
	# Compass: absent or null are both the documented "no direction" form
	# (DATA_DICTIONary §5 vs §7 — see header note); a char value is rejected.
	var dcompasschar := _canon_copy()
	dcompasschar["entities"][0]["type"] = "compass"
	dcompasschar["entities"][0]["dir"] = "R"
	_expect_rejected(dcompasschar, "compass bird must not carry a direction")
	for ok_form in [null, "absent"]:
		var dc := _canon_copy()
		dc["entities"][0]["type"] = "compass"
		if ok_form == null:
			dc["entities"][0]["dir"] = null
		else:
			dc["entities"][0].erase("dir")
		var errs: Array = []
		var lvl := LevelData.parse(dc, errs)
		assert_not_null(lvl, "compass with %s dir must parse: %s" % [str(ok_form), str(errs)])
		if lvl != null:
			# Compass runtime dir is the -1 sentinel (DATA_DICTIONARY §5).
			assert_eq(lvl.entities[0].get("dir"), -1)


func test_schema_invalid_type_rejected() -> void:
	var d := _canon_copy()
	d["entities"][0]["type"] = "deluxe"
	_expect_rejected(d, "type must be standard/locked/double/compass")


func test_schema_obstacle_rules() -> void:
	var donent := _canon_copy()
	donent["obstacles"] = [{"row": 0, "col": 0, "kind": "solid"}]  # bird 1 sits there
	_expect_rejected(donent, "obstacle on an entity cell must be rejected")
	var dontile := _canon_copy()
	dontile["tiles"] = [{"row": 0, "col": 1, "kind": "one_way", "dir": "R"}]
	dontile["obstacles"] = [{"row": 0, "col": 1, "kind": "solid"}]
	_expect_rejected(dontile, "obstacle on a tile cell must be rejected (§9)")
	var doob := _canon_copy()
	doob["obstacles"] = [{"row": 3, "col": 0, "kind": "solid"}]  # rows=3
	_expect_rejected(doob, "obstacle out of bounds must be rejected")
	var dkind := _canon_copy()
	dkind["obstacles"] = [{"row": 2, "col": 2, "kind": "soft"}]
	_expect_rejected(dkind, "obstacle kind must be 'solid'")


func test_schema_tile_rules() -> void:
	var dkind := _canon_copy()
	dkind["tiles"] = [{"row": 1, "col": 1, "kind": "two_way", "dir": "R"}]
	_expect_rejected(dkind, "tile kind must be 'one_way'")
	var ddir := _canon_copy()
	ddir["tiles"] = [{"row": 1, "col": 1, "kind": "one_way"}]
	_expect_rejected(ddir, "tile dir is required")
	var doob := _canon_copy()
	doob["tiles"] = [{"row": 3, "col": 1, "kind": "one_way", "dir": "R"}]
	_expect_rejected(doob, "tile out of bounds must be rejected")


func test_schema_meta_rules() -> void:
	var ddiff := _canon_copy()
	ddiff["meta"]["difficulty"] = 101
	_expect_rejected(ddiff, "difficulty must be 0-100")
	var dband := _canon_copy()
	dband["meta"]["band"] = "nightmare"
	_expect_rejected(dband, "band must be one of the six §10 labels")
	var dtags := _canon_copy()
	dtags["meta"]["mechanicTags"] = "standard"
	_expect_rejected(dtags, "mechanicTags must be an array")
	var demptytag := _canon_copy()
	demptytag["meta"]["mechanicTags"] = ["standard", ""]
	_expect_rejected(demptytag, "mechanicTags entries must be non-empty")
	var dorder := _canon_copy()
	dorder["meta"].erase("uniqueOrder")
	_expect_rejected(dorder, "uniqueOrder is required")
	var dmeta := _canon_copy()
	dmeta.erase("meta")
	_expect_rejected(dmeta, "meta is required")


func test_schema_validation_block_rules() -> void:
	var dsolv := _canon_copy()
	dsolv["validation"].erase("solvable")
	_expect_rejected(dsolv, "validation.solvable is required when the block is present")
	var dneg := _canon_copy()
	dneg["validation"]["firstMoveBranching"] = -1
	_expect_rejected(dneg, "validation.firstMoveBranching must be >= 0")
	var dunknown := _canon_copy()
	dunknown["validation"]["author"] = "ci"
	_expect_rejected(dunknown, "unknown validation field must be rejected")
	var dabsent := _canon_copy()
	dabsent.erase("validation")  # block is optional (CI writes it)
	var errs: Array = []
	assert_not_null(LevelData.parse(dabsent, errs))
	assert_eq(errs.size(), 0)


func test_schema_name_rules() -> void:
	var ddefault := _canon_copy()
	ddefault.erase("name")
	var errs: Array = []
	var lvl := LevelData.parse(ddefault, errs)
	assert_not_null(lvl)
	assert_eq(lvl.name, "w1_04", "name defaults to the id when absent")
	var dempty := _canon_copy()
	dempty["name"] = ""
	_expect_rejected(dempty, "name must be non-empty when present")


# --- TASK-014: LevelManager registry (DEC-002 root; E-003; unlock rule) ---------------


func _write_fixture_file(name: String, data) -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE_ROOT)
	var path := "%s/%s" % [FIXTURE_ROOT, name]
	var f := FileAccess.open(path, FileAccess.WRITE)
	assert_not_null(f, "fixture write failed: %s" % path)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


func _write_lm_fixtures() -> void:
	_write_fixture_file(
		"w1.json",
		[
			_level_dict("w1_01", 1, 1),
			_level_dict("w1_02", 1, 2),
			_level_dict("w1_03", 1, 3),
		]
	)
	_write_fixture_file(
		"w2.json",
		[
			_level_dict("w2_01", 2, 1),
			_level_dict("w2_02", 2, 2),
		]
	)
	# w3: one valid level + one invalid object (entity missing dir).
	var bad := _level_dict("w3_02", 3, 2)
	bad["entities"][0].erase("dir")
	_write_fixture_file("w3.json", [_level_dict("w3_01", 3, 1), bad])
	# w4: wrong root shape (object, not array — DEC-002 violation).
	_write_fixture_file("w4.json", {"levels": []})
	# w5: duplicate id within one file.
	_write_fixture_file("w5.json", [_level_dict("w5_01", 5, 1), _level_dict("w5_01", 5, 1)])


func _fixture_manager() -> LevelManager:
	_write_lm_fixtures()
	return LevelManager.new(FIXTURE_ROOT)


func test_lm_loads_fixture_worlds() -> void:
	var m := _fixture_manager()
	assert_not_null(m.load_level("w1_02"))
	assert_eq(m.load_level("w1_02").id, "w1_02")
	assert_eq(m.load_level("w1_02").world, 1)
	assert_eq(m.load_level("w1_02").index, 2)
	assert_eq(m.load_level("w1_02").rows, 3)
	assert_eq(m.levels_in_world(1).size(), 3)
	assert_eq(m.levels_in_world(2).size(), 2)
	# levels_in_world returns index-sorted arrays (DATA_DICTIONARY §10).
	assert_eq(m.levels_in_world(1)[0].id, "w1_01")
	assert_eq(m.levels_in_world(1)[2].id, "w1_03")
	assert_not_null(m.load_level("w2_01"))


func test_lm_missing_id_returns_null_e003() -> void:
	var m := _fixture_manager()
	for missing in ["w9_01", "w1_16", "w1_99", "nope", ""]:
		assert_null(m.load_level(missing), "E-003: '%s' must resolve null" % missing)
		assert_false(m.has_level(missing))


func test_lm_invalid_object_in_world_file_skipped() -> void:
	var m := _fixture_manager()
	# w3_01 parses; the broken w3_02 object never registers.
	assert_not_null(m.load_level("w3_01"))
	assert_null(m.load_level("w3_02"))
	assert_true(m.load_errors().size() >= 1)
	assert_true(str(m.load_errors()[0]).contains("E-002"))


func test_lm_non_array_root_rejected() -> void:
	var m := _fixture_manager()
	assert_null(m.load_level("w4_01"))
	var found := false
	for e in m.load_errors():
		if str(e).contains("DEC-002"):
			found = true
	assert_true(
		found, "dict root must be reported as a DEC-002 violation: %s" % str(m.load_errors())
	)


func test_lm_duplicate_id_in_file_rejected() -> void:
	var m := _fixture_manager()
	# First occurrence registers; the duplicate is reported.
	assert_not_null(m.load_level("w5_01"))
	var found := false
	for e in m.load_errors():
		if str(e).contains("duplicate"):
			found = true
	assert_true(found, "duplicate id must be reported: %s" % str(m.load_errors()))


func test_lm_default_root_is_empty_until_phase4() -> void:
	# The real data/levels root has no world files yet (content is Phase 4);
	# the registry must fail closed, not crash.
	var m := LevelManager.new()
	assert_null(m.load_level("w1_01"))
	assert_false(m.has_level("w1_01"))
	assert_eq(m.levels_in_world(1).size(), 0)
	assert_false(m.is_unlocked("w1_01"))


func test_lm_sequential_unlock_rule() -> void:
	var m := _fixture_manager()
	# Empty progress: only the first level of world 1 (fresh install, GDD §6.3).
	assert_true(m.is_unlocked("w1_01"))
	assert_false(m.is_unlocked("w1_02"))
	assert_false(m.is_unlocked("w1_03"))
	assert_false(m.is_unlocked("w2_01"))
	assert_false(m.is_unlocked("w2_02"))
	# Clear w1_01: w1_02 opens; world 2 stays closed (world needs ALL of w1).
	m.set_progress({"w1_01": {"cleared": true}})
	assert_true(m.is_unlocked("w1_02"))
	assert_false(m.is_unlocked("w1_03"))
	assert_false(m.is_unlocked("w2_01"))
	# Clear all of w1: w2_01 opens (DATA_DICTIONARY §17 world rule).
	(
		m
		. set_progress(
			{
				"w1_01": {"cleared": true},
				"w1_02": {"cleared": true},
				"w1_03": {"cleared": true},
			}
		)
	)
	assert_true(m.is_unlocked("w2_01"))
	assert_false(m.is_unlocked("w2_02"))
	# Clear w2_01: w2_02 opens.
	(
		m
		. set_progress(
			{
				"w1_01": {"cleared": true},
				"w1_02": {"cleared": true},
				"w1_03": {"cleared": true},
				"w2_01": {"cleared": true},
			}
		)
	)
	assert_true(m.is_unlocked("w2_02"))
	# Unknown ids never unlock.
	assert_false(m.is_unlocked("w9_01"))
	assert_false(m.is_unlocked("w4_01"))


# --- M1 exit criterion: board view displays any level JSON --------------------------


func test_board_view_renders_any_level_json() -> void:
	var lvl := _parse_canonical()
	var model := GridModel.new(lvl)
	var view := BoardView.new()
	add_child_autofree(view)
	view.display(lvl, model, Vector2(960, 864))
	assert_eq(view.cell_node_count(), 9)
	assert_eq(view.bird_node_count(), 4)
	assert_eq(view.cell_size(), 288.0)
	# Placeholder nodes sit at their (row, col) cell origins.
	assert_eq(view.bird_node(2).position, Vector2(288, 0))
	assert_eq(view.bird_node(3).position, Vector2(576, 288))
	# ASCII render of the canonical board (M1 evidence).
	assert_eq(view.render_text(), "RD.\n..U\nL..")
	assert_eq(BoardView.hud_text(model), "Rescued 0 / 4")


func test_board_view_reflects_committed_state() -> void:
	var lvl := _parse_canonical()
	var model := GridModel.new(lvl)
	var view := BoardView.new()
	add_child_autofree(view)
	view.display(lvl, model, Vector2(960, 864))
	assert_true(model.try_escape(2))
	view.display(lvl, model, Vector2(960, 864))  # views re-render on state change
	assert_eq(view.bird_node_count(), 3)
	# Bird 1 rotated R->D in bird 2's row wave; bird 2 is gone (its cell empty).
	assert_eq(view.render_text(), "D..\n..U\nL..")
	assert_eq(BoardView.hud_text(model), "Rescued 1 / 4")


func test_board_view_renders_tiles_and_obstacles() -> void:
	var lvl := _parse_board(
		[{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"}],
		[{"row": 1, "col": 1, "kind": "one_way", "dir": "L"}],
		[{"row": 2, "col": 2, "kind": "solid"}]
	)
	var model := GridModel.new(lvl)
	var view := BoardView.new()
	add_child_autofree(view)
	view.display(lvl, model, Vector2(960, 864))
	# Bird uppercase, tile pass-dir lowercase, obstacle '#'.
	assert_eq(view.render_text(), "R..\n.l.\n..#")


func test_board_view_cell_size_floor() -> void:
	# UI-010 / FR-034: cell = min(availW/cols, availH/rows), floored at 44 dp.
	assert_eq(BoardView.compute_cell_size(Vector2(300, 300), 8, 8), 44.0)
	assert_eq(BoardView.compute_cell_size(Vector2(352, 352), 8, 8), 44.0)
	assert_eq(BoardView.compute_cell_size(Vector2(1080, 864), 8, 8), 108.0)
	assert_eq(BoardView.compute_cell_size(Vector2(960, 864), 3, 3), 288.0)


# --- TASK-011/012: module dependency + single-rules-home audits ----------------------


func _gd_files(dir_path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if entry.begins_with("."):
			entry = dir.get_next()
			continue
		var full := "%s/%s" % [dir_path, entry]
		if dir.current_is_dir():
			out.append_array(_gd_files(full))
		elif entry.ends_with(".gd"):
			out.append(full)
		entry = dir.get_next()
	dir.list_dir_end()
	return out


func test_dependency_rules_no_upward_imports() -> void:
	# TDD §12 rule 1: dependencies point downward only (UI -> Gameplay -> Core).
	for f in _gd_files("res://src/core"):
		var src := FileAccess.get_file_as_string(f)
		assert_false(src.contains("res://src/gameplay"), "%s must not import gameplay" % f)
		assert_false(src.contains("res://src/ui"), "%s must not import ui" % f)
		assert_false(src.contains("res://addons"), "%s must not import addons" % f)
	for f in _gd_files("res://src/gameplay"):
		var src := FileAccess.get_file_as_string(f)
		assert_false(src.contains("res://src/ui"), "%s must not import ui" % f)
		assert_false(src.contains("res://addons"), "%s must not import addons" % f)
		assert_true(
			src.contains("res://src/core") or f.ends_with("board_view.gd"),
			"%s should reference the core layer it renders" % f
		)


func test_levels_access_only_via_level_manager() -> void:
	# TDD §12 rule 5: no module reads data/levels except LevelManager.
	for f in _gd_files("res://src"):
		if f.ends_with("level_manager.gd"):
			continue
		var src := FileAccess.get_file_as_string(f)
		assert_false(src.contains("data/levels"), "%s must go through LevelManager" % f)


func test_grid_model_is_single_rules_home() -> void:
	# TASK-012: rule logic (R1-R10) exists ONLY in GridModel. Mechanical proxy:
	# the rule-bearing function definitions appear in no other src file.
	for f in _gd_files("res://src"):
		var src := FileAccess.get_file_as_string(f)
		var is_rules_home: bool = f.ends_with("src/core/grid_model.gd")
		if not is_rules_home:
			assert_false(src.contains("func try_escape"), "%s duplicates rules home logic" % f)
			assert_false(src.contains("func is_valid_escape"), "%s duplicates rules home logic" % f)


# --- NFR-003 companion: level load timing (loose headless bound) ---------------------


func test_level_load_within_budget() -> void:
	# NFR-003: level load <= 100 ms (low-end). Headless wall-clock is noisy
	# (TEST_PLAN §24) — warm up, take the best of three runs.
	for i in range(3):
		var lvl := _parse_canonical()
		var model := GridModel.new(lvl)
		assert_not_null(model)
	var best := 1000000
	for i in range(3):
		var t0 := Time.get_ticks_msec()
		var lvl := _parse_canonical()
		var model := GridModel.new(lvl)
		assert_ne(model.state_key(), "", "state key must be derivable")
		var dt := Time.get_ticks_msec() - t0
		best = min(best, dt)
	assert_lt(best, 100, "level load must stay under the NFR-003 budget (best of 3)")
