# level_data.gd — LevelData: strict parser + immutable value object for one level
# (schema v2). TASK-013 / FR-013 / PRD §15.
#
# Normative sources (DATA_DICTIONARY.md):
#   §10    level field table + validation rules      §10.1   formal JSON schema
#   §5     direction encoding                        §7–§9   entity/tile/obstacle fields
#   §22    validation-rules summary                  §23     error codes (E-002 here)
# Strict mode everywhere (GDD §13.1): unknown fields are ERRORS, never warnings.
# Runtime direction encoding is the int enum (§5); JSON chars are converted on
# parse; compass carries no direction (runtime sentinel -1, state-key char 'X').
#
# ID NOTE (CR-015, TDD §38.2): the GDD's own examples use zero-padded two-digit
# indexes ("w1_04", "w3_07" — DATA_DICTIONARY §2, §24.1, GDD §13.2) while the
# §10.1 schema pattern forbids the leading zero. This parser accepts BOTH forms
# and normalizes to the int fields; the discrepancy is recorded as CR-015.
#
# Parse failures never crash (TDD §29): parse() collects E-002 messages into
# `errors` and returns null. Callers decide how to surface them (TDD §30).

class_name LevelData
extends RefCounted

# --- Schema tables (DATA_DICTIONARY §7–§10; strict-mode field lists) ----------

const ENTITY_TYPES: Array = ["standard", "locked", "double", "compass"]
const BANDS: Array = ["tutorial", "beginner", "easy", "medium", "hard", "expert"]
const TILE_KINDS: Array = ["one_way"]
const OBSTACLE_KINDS: Array = ["solid"]
const DIR_CHARS: Array = ["U", "R", "D", "L"]
const _ALLOWED_ROOT: Array = [
	"version",
	"id",
	"world",
	"index",
	"name",
	"grid",
	"entities",
	"tiles",
	"obstacles",
	"meta",
	"validation",
]
const _ALLOWED_GRID: Array = ["rows", "cols"]
const _ALLOWED_ENTITY: Array = ["id", "type", "row", "col", "dir"]
const _ALLOWED_TILE: Array = ["row", "col", "kind", "dir"]
const _ALLOWED_OBSTACLE: Array = ["row", "col", "kind"]
const _ALLOWED_META: Array = ["difficulty", "band", "mechanicTags", "uniqueOrder", "authorNote"]
const _ALLOWED_VALIDATION: Array = ["solvable", "firstMoveBranching", "forcedDepth", "solverMs"]

# --- Parsed values (treat as immutable after parse) ----------------------------

var version: int = 0
var id: String = ""
var world: int = 0
var index: int = 0
var name: String = ""
var rows: int = 0
var cols: int = 0
# entities: {id:int, type:String, row:int, col:int, dir:int} — dir is the int
# enum (0..3); compass birds carry -1. Sorted ascending by id (canonical scan
# order, DATA_DICTIONARY §2).
var entities: Array[Dictionary] = []
# tiles: {row:int, col:int, kind:String, dir:int} (dir int enum; one_way pass dir).
var tiles: Array[Dictionary] = []
# obstacles: {row:int, col:int, kind:String}.
var obstacles: Array[Dictionary] = []
# meta: {difficulty:int, band:String, mechanicTags:Array, uniqueOrder:bool, authorNote:String}.
var meta: Dictionary = {}
# validation: optional CI-written block (shape-validated only; hand-edit
# rejection is the validator's job, Phase 3 — TDD §23).
var validation: Dictionary = {}


## Parses one level object (schema v2). Returns the LevelData on success, or null
## after appending E-002 messages to `errors` (all violations are collected).
static func parse(raw: Variant, errors: Array) -> LevelData:
	if not (raw is Dictionary):
		errors.append("E-002: level object must be a JSON object, got %s" % typeof_str(raw))
		return null
	var d: Dictionary = raw
	_check_unknown_fields(d, _ALLOWED_ROOT, "", errors)

	var bad := false

	# --- version -------------------------------------------------------------
	if not (d.get("version") is int):
		errors.append("E-002: version must be the integer 2 (schema v2)")
		bad = true
	elif d.get("version") != 2:
		errors.append("E-002: version must equal 2, got %s" % str(d.get("version")))
		bad = true

	# --- id / world / index ---------------------------------------------------
	var parsed_id := {}
	if not (d.get("id") is String):
		errors.append("E-002: id must be a string")
		bad = true
	else:
		parsed_id = parse_level_id(d.get("id"))
		if parsed_id.is_empty():
			errors.append(
				(
					"E-002: id '%s' does not match w{world}_{index} (world 1-8, index 1-15)"
					% d.get("id")
				)
			)
			bad = true
	for field in ["world", "index"]:
		if not (d.get(field) is int):
			errors.append("E-002: %s must be an integer" % field)
			bad = true
	if not parsed_id.is_empty() and (d.get("world") is int) and (d.get("index") is int):
		if d.get("world") != parsed_id.get("world"):
			errors.append(
				(
					"E-002: id '%s' declares world %d but the world field says %s"
					% [d.get("id"), parsed_id.get("world"), str(d.get("world"))]
				)
			)
			bad = true
		if d.get("index") != parsed_id.get("index"):
			errors.append(
				(
					"E-002: id '%s' declares index %d but the index field says %s"
					% [d.get("id"), parsed_id.get("index"), str(d.get("index"))]
				)
			)
			bad = true
	if (d.get("world") is int) and not (d.get("world") >= 1 and d.get("world") <= 8):
		errors.append("E-002: world must be 1-8, got %s" % str(d.get("world")))
		bad = true
	if (d.get("index") is int) and not (d.get("index") >= 1 and d.get("index") <= 15):
		errors.append("E-002: index must be 1-15, got %s" % str(d.get("index")))
		bad = true

	# --- name (optional; defaults to id; non-empty when present) ---------------
	if d.has("name"):
		if not (d.get("name") is String):
			errors.append("E-002: name must be a string")
			bad = true
		elif (d.get("name") as String).is_empty():
			errors.append("E-002: name must be non-empty when present")
			bad = true

	# --- grid -------------------------------------------------------------------
	if not (d.get("grid") is Dictionary):
		errors.append("E-002: grid must be an object with rows and cols")
		bad = true
	else:
		var grid: Dictionary = d.get("grid")
		_check_unknown_fields(grid, _ALLOWED_GRID, "grid", errors)
		for dim in ["rows", "cols"]:
			if not (grid.get(dim) is int):
				errors.append("E-002: grid.%s must be an integer" % dim)
				bad = true
		if grid.get("rows") is int:
			if not (
					grid.get("rows") >= GameConstants.GRID_MIN_ROWS
					and grid.get("rows") <= GameConstants.GRID_MAX_ROWS
				):
				errors.append(
						(
							"E-002: grid.rows must be %d-%d, got %s"
							% [
								GameConstants.GRID_MIN_ROWS,
								GameConstants.GRID_MAX_ROWS,
								str(grid.get("rows"))
							]
						)
					)
					bad = true
		if grid.get("cols") is int:
			if not (
					grid.get("cols") >= GameConstants.GRID_MIN_COLS
					and grid.get("cols") <= GameConstants.GRID_MAX_COLS
				):
				errors.append(
						(
							"E-002: grid.cols must be %d-%d, got %s"
							% [
								GameConstants.GRID_MIN_COLS,
								GameConstants.GRID_MAX_COLS,
								str(grid.get("cols"))
							]
						)
					)
					bad = true

	# --- entities ---------------------------------------------------------------
	var out_entities: Array[Dictionary] = []
	if not (d.get("entities") is Array):
		errors.append("E-002: entities must be an array")
		bad = true
	else:
		var ents: Array = d.get("entities")
		if ents.size() < 1 or ents.size() > GameConstants.MAX_ENTITIES:
			errors.append(
				(
					"E-002: entities must hold 1-%d birds, got %d"
					% [GameConstants.MAX_ENTITIES, ents.size()]
				)
			)
			bad = true
		var seen_ids := {}
		var seen_cells := {}
		var nrows: int = (
				(d.get("grid") as Dictionary).get("rows", 0) if (d.get("grid") is Dictionary) else 0
			)
		var ncols: int = (
				(d.get("grid") as Dictionary).get("cols", 0) if (d.get("grid") is Dictionary) else 0
			)
		for i in range(ents.size()):
			var e = ents[i]
			var path := "entities[%d]" % i
			if not (e is Dictionary):
				errors.append("E-002: %s must be an object" % path)
				bad = true
				continue
			var ed: Dictionary = e
			_check_unknown_fields(ed, _ALLOWED_ENTITY, path, errors)
			if not (ed.get("id") is int) or not (ed.get("id") >= 1):
				errors.append("E-002: %s.id must be an integer >= 1" % path)
				bad = true
			elif seen_ids.has(ed.get("id")):
				errors.append(
					(
						"E-002: %s.id %s is used twice (unique ids required)"
						% [path, str(ed.get("id"))]
					)
				)
				bad = true
			else:
				seen_ids[ed.get("id")] = true
			if not ENTITY_TYPES.has(ed.get("type")):
				errors.append("E-002: %s.type must be one of %s" % [path, str(ENTITY_TYPES)])
				bad = true
			for coord in ["row", "col"]:
				if not (ed.get(coord) is int):
					errors.append("E-002: %s.%s must be an integer" % [path, coord])
					bad = true
			if (ed.get("row") is int) and (ed.get("col") is int):
				var rr: int = ed.get("row")
				var cc: int = ed.get("col")
				if nrows > 0 and (rr < 0 or rr >= nrows):
					errors.append("E-002: %s.row %d out of bounds 0-%d" % [path, rr, nrows - 1])
					bad = true
				if ncols > 0 and (cc < 0 or cc >= ncols):
					errors.append("E-002: %s.col %d out of bounds 0-%d" % [path, cc, ncols - 1])
					bad = true
				var cell_key := Vector2i(rr, cc)
				if seen_cells.has(cell_key):
					errors.append(
						"E-002: %s at (%d,%d) shares a cell with another entity" % [path, rr, cc]
					)
					bad = true
				else:
					seen_cells[cell_key] = true
			# dir: conditional per type (DATA_DICTIONARY §7). Non-compass requires a
			# U/R/D/L char; compass must not carry a direction (absent, or null which
			# §5 documents as the compass JSON representation).
			var is_compass: bool = ed.get("type") == "compass"
			var has_dir_key: bool = ed.has("dir")
			var dir_val = ed.get("dir")
			if is_compass:
				if has_dir_key and dir_val != null:
					errors.append(
							"E-002: %s is a compass bird and must not carry a direction" % path
					)
					bad = true
			else:
				if not has_dir_key or dir_val == null:
					errors.append("E-002: %s.dir is required for non-compass birds" % path)
					bad = true
				elif not (dir_val is String) or not DIR_CHARS.has(dir_val):
					errors.append(
							"E-002: %s.dir must be one of U/R/D/L, got %s" % [path, str(dir_val)]
						)
					bad = true
			# Build the runtime record (dir converts to the int enum; compass keeps -1).
			var dir_int := -1
			if not is_compass and (dir_val is String) and DIR_CHARS.has(dir_val):
				dir_int = Directions.from_char(dir_val)
			(
				out_entities
				. append(
					{
						"id": ed.get("id"),
						"type": ed.get("type"),
						"row": ed.get("row"),
						"col": ed.get("col"),
						"dir": dir_int,
					}
					)
				)

	# --- tiles (optional; Post-MVP content, schema fields exist now) -------------
	var out_tiles: Array[Dictionary] = []
	if d.has("tiles"):
		if not (d.get("tiles") is Array):
			errors.append("E-002: tiles must be an array")
			bad = true
		else:
			var tlist: Array = d.get("tiles")
			var nrows2 := (
					(d.get("grid") as Dictionary).get("rows", 0) if (d.get("grid") is Dictionary) else 0
				)
			var ncols2 := (
					(d.get("grid") as Dictionary).get("cols", 0) if (d.get("grid") is Dictionary) else 0
				)
			for i in range(tlist.size()):
				var t = tlist[i]
				var path := "tiles[%d]" % i
				if not (t is Dictionary):
					errors.append("E-002: %s must be an object" % path)
					bad = true
					continue
				var td: Dictionary = t
				_check_unknown_fields(td, _ALLOWED_TILE, path, errors)
				var tile_ok := true
				if not TILE_KINDS.has(td.get("kind")):
					errors.append("E-002: %s.kind must be 'one_way'" % path)
					tile_ok = false
				if not (td.get("dir") is String) or not DIR_CHARS.has(td.get("dir")):
					errors.append("E-002: %s.dir must be U/R/D/L" % path)
					tile_ok = false
				for coord in ["row", "col"]:
					if not (td.get(coord) is int):
						errors.append("E-002: %s.%s must be an integer" % [path, coord])
						tile_ok = false
				if tile_ok and nrows2 > 0 and ncols2 > 0:
					var tr: int = td.get("row")
					var tc: int = td.get("col")
					if tr < 0 or tr >= nrows2 or tc < 0 or tc >= ncols2:
						errors.append("E-002: %s at (%d,%d) out of bounds" % [path, tr, tc])
						tile_ok = false
				if tile_ok:
					(
						out_tiles
						. append(
							{
								"row": td.get("row"),
								"col": td.get("col"),
								"kind": td.get("kind"),
								"dir": Directions.from_char(td.get("dir")),
							}
							)
						)
				else:
					bad = true

	# --- obstacles (optional; Post-MVP content, schema fields exist now) ---------
	var out_obstacles: Array[Dictionary] = []
	if d.has("obstacles"):
		if not (d.get("obstacles") is Array):
			errors.append("E-002: obstacles must be an array")
			bad = true
		else:
			var olist: Array = d.get("obstacles")
			var nrows3 := (
					(d.get("grid") as Dictionary).get("rows", 0) if (d.get("grid") is Dictionary) else 0
				)
			var ncols3 := (
					(d.get("grid") as Dictionary).get("cols", 0) if (d.get("grid") is Dictionary) else 0
				)
			for i in range(olist.size()):
				var o = olist[i]
				var path := "obstacles[%d]" % i
				if not (o is Dictionary):
					errors.append("E-002: %s must be an object" % path)
					bad = true
					continue
				var od: Dictionary = o
				_check_unknown_fields(od, _ALLOWED_OBSTACLE, path, errors)
				var obs_ok := true
				if not OBSTACLE_KINDS.has(od.get("kind")):
					errors.append("E-002: %s.kind must be 'solid'" % path)
					obs_ok = false
				for coord in ["row", "col"]:
					if not (od.get(coord) is int):
						errors.append("E-002: %s.%s must be an integer" % [path, coord])
						obs_ok = false
				if obs_ok and nrows3 > 0 and ncols3 > 0:
					var orow: int = od.get("row")
					var ocol: int = od.get("col")
					if orow < 0 or orow >= nrows3 or ocol < 0 or ocol >= ncols3:
						errors.append("E-002: %s at (%d,%d) out of bounds" % [path, orow, ocol])
						obs_ok = false
					# DATA_DICTIONARY §9: an obstacle must not collide with an entity
					# or tile cell.
					for eb in out_entities:
						if eb.get("row") == orow and eb.get("col") == ocol:
							errors.append(
									"E-002: %s at (%d,%d) collides with an entity" % [path, orow, ocol]
								)
								obs_ok = false
					for tb in out_tiles:
						if tb.get("row") == orow and tb.get("col") == ocol:
							errors.append(
									"E-002: %s at (%d,%d) collides with a tile" % [path, orow, ocol]
								)
								obs_ok = false
				if obs_ok:
					(
						out_obstacles
						. append(
							{
								"row": od.get("row"),
								"col": od.get("col"),
								"kind": od.get("kind"),
							}
							)
						)
				else:
					bad = true

	# --- meta ---------------------------------------------------------------------
	var out_meta := {}
	if not (d.get("meta") is Dictionary):
		errors.append("E-002: meta must be an object")
		bad = true
	else:
		var md: Dictionary = d.get("meta")
		_check_unknown_fields(md, _ALLOWED_META, "meta", errors)
		var meta_ok := true
		if (
			not (md.get("difficulty") is int)
			or not (md.get("difficulty") >= 0 and md.get("difficulty") <= 100)
			):
			errors.append("E-002: meta.difficulty must be an integer 0-100")
			meta_ok = false
		if not BANDS.has(md.get("band")):
			errors.append("E-002: meta.band must be one of %s" % str(BANDS))
			meta_ok = false
		if not (md.get("mechanicTags") is Array):
			errors.append("E-002: meta.mechanicTags must be an array of non-empty strings")
			meta_ok = false
		else:
			for tag in md.get("mechanicTags"):
				if not (tag is String) or (tag as String).is_empty():
					errors.append("E-002: meta.mechanicTags entries must be non-empty strings")
					meta_ok = false
		if not (md.get("uniqueOrder") is bool):
			errors.append("E-002: meta.uniqueOrder must be a boolean")
			meta_ok = false
		if md.has("authorNote") and not (md.get("authorNote") is String):
			errors.append("E-002: meta.authorNote must be a string")
			meta_ok = false
		if not meta_ok:
			bad = true
		else:
			out_meta = {
				"difficulty": md.get("difficulty"),
				"band": md.get("band"),
				"mechanicTags": (md.get("mechanicTags") as Array).duplicate(),
				"uniqueOrder": md.get("uniqueOrder"),
				"authorNote": md.get("authorNote", ""),
			}

	# --- validation (optional; CI-written; shape-checked only) --------------------
	var out_validation := {}
	if d.has("validation"):
		if not (d.get("validation") is Dictionary):
			errors.append("E-002: validation must be an object")
			bad = true
		else:
			var vd: Dictionary = d.get("validation")
			_check_unknown_fields(vd, _ALLOWED_VALIDATION, "validation", errors)
			var val_ok := true
			if not (vd.get("solvable") is bool):
				errors.append("E-002: validation.solvable must be a boolean")
				val_ok = false
			for num_field in ["firstMoveBranching", "forcedDepth"]:
					if not (vd.get(num_field) is int) or not (vd.get(num_field) >= 0):
						errors.append("E-002: validation.%s must be an integer >= 0" % num_field)
						val_ok = false
				if not (vd.get("solverMs") is int) and not (vd.get("solverMs") is float):
					errors.append("E-002: validation.solverMs must be a number >= 0")
					val_ok = false
				elif (
						(vd.get("solverMs") is int or vd.get("solverMs") is float)
						and vd.get("solverMs") < 0
					):
					errors.append("E-002: validation.solverMs must be a number >= 0")
					val_ok = false
				if not val_ok:
					bad = true
				else:
					out_validation = {
						"solvable": vd.get("solvable"),
						"firstMoveBranching": vd.get("firstMoveBranching"),
						"forcedDepth": vd.get("forcedDepth"),
						"solverMs": vd.get("solverMs"),
					}

	if bad or not errors.is_empty():
		return null

	# --- assemble -----------------------------------------------------------------
	var lvl := LevelData.new()
	lvl.version = d.get("version")
	lvl.id = d.get("id")
	lvl.world = d.get("world")
	lvl.index = d.get("index")
	lvl.name = d.get("name", lvl.id)
	lvl.rows = (d.get("grid") as Dictionary).get("rows")
	lvl.cols = (d.get("grid") as Dictionary).get("cols")
	lvl.entities = out_entities
	lvl.tiles = out_tiles
	lvl.obstacles = out_obstacles
	lvl.meta = out_meta
	lvl.validation = out_validation
	lvl.entities.sort_custom(func(a, b): return a.get("id") < b.get("id"))
	return lvl


## Parses "w{world}_{index}" (world 1-8, index 1-15). Accepts the zero-padded
## two-digit index form used by the GDD's examples ("w1_04") and the unpadded
## form of the §10.1 schema ("w1_4"). Returns {world:int, index:int} or {}.
# gdlint: disable=max-returns
static func parse_level_id(id: String) -> Dictionary:
	if not id.begins_with("w"):
		return {}
	var under := id.find("_")
	if under == -1:
		return {}
	var world_s := id.substr(1, under - 1)
	var index_s := id.substr(under + 1)
	if world_s.length() != 1 or not "12345678".contains(world_s):
		return {}
	var index := -1
	if index_s.length() == 2 and index_s.begins_with("0"):
		# Zero-padded form "01".."09" (GDD examples; CR-015).
		if not "123456789".contains(index_s.substr(1, 1)):
			return {}
		index = index_s.to_int()
	elif not index_s.begins_with("0") and index_s.is_valid_int():
		index = index_s.to_int()
	else:
		return {}
	if index < 1 or index > 15:
		return {}
	return {"world": world_s.to_int(), "index": index}


## One-line description for logs (TDD §36 diagnostics).
func summary() -> String:
	return (
		"%s %dx%d birds=%d tiles=%d obstacles=%d"
		% [id, rows, cols, entities.size(), tiles.size(), obstacles.size()]
	)


static func _check_unknown_fields(
	d: Dictionary, allowed: Array, where: String, errors: Array
) -> void:
	for key in d:
		if not allowed.has(key):
			(
				errors
				. append(
					(
						"E-002: %s%s%s is not a schema v2 field (strict mode: unknown fields are errors)"
						% [where, "." if where != "" else "", str(key)]
					)
				)
				)


static func typeof_str(v: Variant) -> String:
	return type_string(typeof(v))
