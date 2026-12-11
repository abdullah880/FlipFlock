# directions.gd — direction enum, JSON char mapping, and pure direction math.
# DATA_DICTIONARY §5 is authoritative:
#   0=UP (−1,0) 'U'   1=RIGHT (0,+1) 'R'   2=DOWN (+1,0) 'D'   3=LEFT (0,−1) 'L'
#   CW rotation: (dir + delta) mod 4; delta 1 standard, 2 double (Post-MVP).
#   Compass sentinel in state keys: 'X' (Post-MVP).
# This file is pure data + math helpers. It contains NO gameplay rules — rule logic
# (R1–R10) lives only in GridModel (TDD §12 rule 2; lands Phase 1/2).

class_name Directions
extends RefCounted


enum { UP = 0, RIGHT = 1, DOWN = 2, LEFT = 3 }


const CHARS: Array = ["U", "R", "D", "L"]
const COMPASS_CHAR: String = "X"
const STEPS: Dictionary = {
	UP: Vector2i(-1, 0),
	RIGHT: Vector2i(0, 1),
	DOWN: Vector2i(1, 0),
	LEFT: Vector2i(0, -1),
}


## Returns the JSON serialization char for a direction code, or "" when invalid.
static func to_char(dir_code: int) -> String:
	if dir_code >= 0 and dir_code < CHARS.size():
		return CHARS[dir_code]
	return ""


## Parses a JSON direction char into its code; returns -1 when unknown.
static func from_char(dir_char: String) -> int:
	var idx := CHARS.find(dir_char)
	if idx == -1:
		return -1
	return idx


## Step (dRow, dCol) for a direction code; Vector2i.ZERO for invalid input.
static func step(dir_code: int) -> Vector2i:
	if STEPS.has(dir_code):
		return STEPS[dir_code]
	return Vector2i.ZERO


## Clockwise rotation by delta (1 = standard 90° CW, 2 = double, per DATA_DICTIONARY §5).
## Returns -1 for invalid input so callers can reject (TDD §29 input validation).
static func rotate_cw(dir_code: int, delta: int) -> int:
	if dir_code < 0 or dir_code >= CHARS.size():
		return -1
	if delta < 0:
		return -1
	return (dir_code + delta) % CHARS.size()


## True when dir_code is a valid direction code (0..3).
static func is_valid(dir_code: int) -> bool:
	return dir_code >= 0 and dir_code < CHARS.size()
