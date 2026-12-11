# board_view.gd — Phase 1 MINIMAL board view (roadmap P1: "minimal board view
# rendering any level JSON"; M1 exit criterion). The full BoardView spec
# (auto-scale against safe areas, 8% resolution dimming, confetti, pooling —
# TDD §17) lands in Phase 5 (TASK-045); this file is deliberately tiny.
#
# Views render committed state only and never write to the model (TDD §12
# rule 3). Placeholder visuals per ASSET_MANIFEST §13: gray boxes + unicode
# arrows, ≥3:1 contrast, each tagged TODO with its ASSET-ID; placeholders never
# ship (P8 gate). The PROVISIONAL palette (game_constants.gd) is NOT used by
# rendering until the GDD §7.2 palette is reconciled — neutral grays only.
#
# Board auto-scale rule (UI-010 / FSD §10 / GDD §15.1):
#   cellSize = max(44 dp, floor(min(availWidth / cols, availHeight / rows)))

class_name BoardView
extends Node2D

# Placeholder grays (ASSET_MANIFEST §13 gray-box policy; NOT palette colors).
const PLACEHOLDER_CELL_A := Color(0.90, 0.90, 0.90)  # checker a (TODO ASSET-006)
const PLACEHOLDER_CELL_B := Color(0.82, 0.82, 0.82)  # checker b (TODO ASSET-006)
const PLACEHOLDER_OBSTACLE := Color(0.35, 0.35, 0.35)  # solid block (TODO ASSET-009)
const PLACEHOLDER_BIRD := Color(0.20, 0.20, 0.20)  # charcoal glyph, ≥3:1 on cell (TODO ASSET-001)
const PLACEHOLDER_TILE := Color(0.55, 0.55, 0.55)  # one-way pass-dir glyph (TODO ASSET-008)

var _level_rows: int = 0
var _level_cols: int = 0
var _cell_size: float = 0.0
var _cells: Array = []
var _bird_by_cell: Dictionary = {}  # Vector2i -> Label (one bird max per cell, R1)
var _bird_by_id: Dictionary = {}  # id:int -> Label
var _tile_by_cell: Dictionary = {}  # Vector2i -> Label
var _obstacle_by_cell: Dictionary = {}  # Vector2i -> ColorRect


## Builds the board from a level + its live model state. Call again after any
## committed change to re-render (views poll state; they receive no writes).
func display(level: LevelData, model: GridModel, avail: Vector2) -> void:
	_clear()
	_level_rows = level.rows
	_level_cols = level.cols
	_cell_size = compute_cell_size(avail, level.rows, level.cols)
	for r in range(level.rows):
		for c in range(level.cols):
			var cell := ColorRect.new()
			cell.color = PLACEHOLDER_CELL_A if (r + c) % 2 == 0 else PLACEHOLDER_CELL_B
			cell.size = Vector2(_cell_size, _cell_size)
			cell.position = _cell_origin(r, c)
			add_child(cell)
			_cells.append(cell)
	for t in level.tiles:
		var tile_label := Label.new()
		tile_label.text = _dir_char(t.get("dir")).to_lower()
		tile_label.modulate = PLACEHOLDER_TILE
		tile_label.position = _cell_origin(t.get("row"), t.get("col"))
		tile_label.size = Vector2(_cell_size, _cell_size)
		_tile_by_cell[Vector2i(t.get("row"), t.get("col"))] = tile_label
		add_child(tile_label)
	for o in level.obstacles:
		var block := ColorRect.new()
		block.color = PLACEHOLDER_OBSTACLE
		block.size = Vector2(_cell_size, _cell_size)
		block.position = _cell_origin(o.get("row"), o.get("col"))
		_obstacle_by_cell[Vector2i(o.get("row"), o.get("col"))] = block
		add_child(block)
	for b in model.all_birds():
		var glyph := Label.new()
		glyph.text = _dir_char(b.get("dir"))
		glyph.modulate = PLACEHOLDER_BIRD
		glyph.position = _cell_origin(b.get("row"), b.get("col"))
		glyph.size = Vector2(_cell_size, _cell_size)
		_bird_by_id[b.get("id")] = glyph
		_bird_by_cell[Vector2i(b.get("row"), b.get("col"))] = glyph
		add_child(glyph)
	# Center the board block horizontally (Node2D position; DEC-010 safe-area
	# layout is Phase 5 scope).
	position.x = (GameConstants.DESIGN_WIDTH - _level_cols * _cell_size) / 2.0
	position.y = 0.0


## ASCII dump of the CURRENT rendered board (headless "displays any level JSON"
## evidence — M1 exit criterion). Birds render their direction char (compass
## 'X'), obstacles '#', one-way tiles their lowercase pass-direction char;
## empty cells '.'. A bird standing on a tile renders as the bird char (the
## tile-under-bird edge case is T35, Phase 5+).
func render_text() -> String:
	var lines := []
	for r in range(_level_rows):
		var line := ""
		for c in range(_level_cols):
			var key := Vector2i(r, c)
			if _bird_by_cell.has(key):
				line += (_bird_by_cell[key] as Label).text
			elif _obstacle_by_cell.has(key):
				line += "#"
			elif _tile_by_cell.has(key):
				line += (_tile_by_cell[key] as Label).text
			else:
				line += "."
		lines.append(line)
	return "\n".join(lines)


## HUD text surface (FR-012 / TASK-021): "Rescued X / N". X = rescued_count()
## (identical to moves()); N = total birds. The on-screen HUD widget itself is
## Phase 5 scope (TASK-048).
static func hud_text(model: GridModel) -> String:
	return "Rescued %d / %d" % [model.rescued_count(), model.total_birds()]


## UI-010 cell auto-scale: min of the per-axis fits, floored at CELL_MIN_DP.
static func compute_cell_size(avail: Vector2, rows: int, cols: int) -> float:
	var fit := min(avail.x / cols, avail.y / rows)
	return max(GameConstants.CELL_MIN_DP, floor(fit))


func cell_size() -> float:
	return _cell_size


func bird_node_count() -> int:
	return _bird_by_id.size()


func cell_node_count() -> int:
	return _cells.size()


func bird_node(bird_id: int) -> Label:
	return _bird_by_id.get(bird_id, null)


# --- Internals -----------------------------------------------------------------


func _cell_origin(r: int, c: int) -> Vector2:
	return Vector2(c * _cell_size, r * _cell_size)


func _dir_char(dir: int) -> String:
	if not Directions.is_valid(dir):
		return Directions.COMPASS_CHAR
	return Directions.to_char(dir)


func _clear() -> void:
	for n in get_children():
		remove_child(n)
		n.queue_free()
	_cells = []
	_bird_by_cell = {}
	_bird_by_id = {}
	_tile_by_cell = {}
	_obstacle_by_cell = {}
