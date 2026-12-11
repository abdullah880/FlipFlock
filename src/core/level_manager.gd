# level_manager.gd — registry of world files + unlock queries.
# TASK-014 / FR-013 / TDD §15 / DATA_DICTIONARY §2, §11, §17.
#
# DEC-002 [PROPOSED] is applied as the working default (roadmap P1 scope lists it):
# a world file `data/levels/w{n}.json` is a JSON ARRAY of level objects
# (each object carries world+index — no wrapper). It remains [PROPOSED] in
# TDD §38.1 until the designer ratifies it (required before Phase 4 tooling).
#
# Data access to levels goes ONLY through this module (TDD §12 rule 5); nothing
# else may read data/levels/*.json.
#
# Registry scope note: LevelManager enforces STRUCTURAL validity (root shape,
# strict per-level schema, world consistency, id uniqueness). The full content
# gates (exactly 15 levels per world, §4.5 gates, validation blocks) are the
# Phase 3/4 validator's job (FR-040) — the runtime registry stays usable while
# content is still being authored.
#
# is_unlocked implements the sequential rule (GDD §9.1): within a world the
# previous level must be cleared; a world's first level unlocks when ALL levels
# of the previous world are cleared (DATA_DICTIONARY §17). Progress arrives via
# set_progress(); SaveManager wires the real save data in Phase 6 (TASK-060+).

class_name LevelManager
extends RefCounted

const DEFAULT_ROOT: String = "res://data/levels"
const WORLDS_MAX: int = 8  # GDD §13.1: worlds 1..8

var _root: String = DEFAULT_ROOT
var _levels: Dictionary = {}  # id:String -> LevelData
var _by_world: Dictionary = {}  # world:int -> Array[LevelData] sorted by index
var _progress: Dictionary = {}  # id:String -> {cleared: bool, ...} (DATA_DICTIONARY §17)
var _loaded: bool = false
var _load_errors: Array = []  # world-file problems, surfaced via load_errors()


func _init(root: String = DEFAULT_ROOT) -> void:
	_root = root


## Loads every world file under the registry root (idempotent). Missing world
## files are expected until Phase 4 authors them — not an error. Unreadable or
## structurally invalid files are recorded in load_errors() and skipped (their
## levels then resolve as E-003 on load_level).
func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for world in range(1, WORLDS_MAX + 1):
		_load_world_file(world)


## Returns the LevelData for `id`, or null after push_error (E-003 path,
## TDD §29: errors as return codes, never crashes).
func load_level(id: String) -> LevelData:
	ensure_loaded()
	if _levels.has(id):
		return _levels[id]
	push_error(
		"E-003 E_LEVEL_NOT_FOUND: '%s' is not in the level registry (root: %s)" % [id, _root]
	)
	return null


func has_level(id: String) -> bool:
	ensure_loaded()
	return _levels.has(id)


## All registered levels of one world, sorted by index (empty if none authored).
func levels_in_world(world: int) -> Array:
	ensure_loaded()
	var list: Array = _by_world.get(world, [])
	return list.duplicate()


## Supplies the cleared-level map used by is_unlocked. Shape per
## DATA_DICTIONARY §17: {level_id: {cleared: bool, stars: int, bestTimeSec: ...}}.
## Tests call this directly; Phase 6's SaveManager becomes the caller in-game.
func set_progress(levels: Dictionary) -> void:
	_progress = levels


## Sequential unlock rule (GDD §9.1 / FR-014 / FSD §24). w1_01 is always
## unlocked; level n>1 needs level n-1 cleared; a world's first level needs the
## previous world fully cleared. Unknown ids are never unlocked.
func is_unlocked(id: String) -> bool:
	ensure_loaded()
	if not _levels.has(id):
		return false
	var lvl: LevelData = _levels[id]
	if lvl.world == 1 and lvl.index == 1:
		return true
	if lvl.index > 1:
		return _is_cleared(_sibling_id(lvl.world, lvl.index - 1))
	# First level of a world: every level of the previous world must be cleared.
	var prev_levels: Array = _by_world.get(lvl.world - 1, [])
	if prev_levels.is_empty():
		return false
	for pl in prev_levels:
		if not _is_cleared(pl.id):
			return false
	return true


## World-file problems found during ensure_loaded (E-001/E-002 class).
func load_errors() -> Array:
	return _load_errors.duplicate()


func _load_world_file(world: int) -> void:
	var path := "%s/w%d.json" % [_root, world]
	if not FileAccess.file_exists(path):
		return  # world not authored yet (Phase 4) — expected, not an error
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if parsed == null:
		_load_errors.append("w%d.json is not valid JSON (E-001)" % world)
		return
	if not (parsed is Array):
		_load_errors.append(
			(
				"w%d.json root must be a JSON array of level objects (DEC-002); got %s (E-002)"
				% [world, type_string(typeof(parsed))]
			)
		)
		return
	for raw_entry in parsed:
		var errs: Array = []
		var level := LevelData.parse(_normalize_json_numbers(raw_entry), errs)
		if level == null:
			_load_errors.append(
				"w%d.json: invalid level object skipped (E-002): %s" % [world, str(errs)]
			)
			continue
		if level.world != world:
			_load_errors.append(
				(
					"w%d.json: level '%s' declares world %d — misplaced (E-002)"
					% [world, level.id, level.world]
				)
			)
			continue
		if _levels.has(level.id):
			_load_errors.append("w%d.json: duplicate level id '%s' (E-002)" % [world, level.id])
			continue
		_levels[level.id] = level
		var list: Array = _by_world.get(level.world, [])
		list.append(level)
		_by_world[level.world] = list
	for world_key in _by_world:
		var levels: Array = _by_world[world_key]
		levels.sort_custom(func(a, b): return a.index < b.index)


func _is_cleared(id: String) -> bool:
	var record: Dictionary = _progress.get(id, {})
	return record.get("cleared", false) == true


## Godot's JSON.parse_string returns FLOAT for every number (verified on
## 4.3-stable: '2' parses as 2.0). The schema's int fields are integral, so the
## registry converts integral floats back to int at the JSON boundary;
## genuinely fractional values stay float and then fail LevelData's strict
## int checks — strictness is preserved, only the transport artifact is fixed.
func _normalize_json_numbers(value):
	if value is float:
		if value == floor(value) and abs(value) < 9007199254740992.0:
			return int(value)
		return value
	if value is Array:
		var out_arr := []
		for item in value:
			out_arr.append(_normalize_json_numbers(item))
		return out_arr
	if value is Dictionary:
		var out_d := {}
		for key in value:
			out_d[key] = _normalize_json_numbers(value[key])
		return out_d
	return value


func _sibling_id(world: int, index: int) -> String:
	# Canonical zero-padded two-digit form used by the GDD examples (CR-015).
	return "w%d_%02d" % [world, index]
