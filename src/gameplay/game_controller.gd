# game_controller.gd — gameplay FSM owning exactly one GridModel
# (res://src/core/grid_model.gd) per level attempt (DEC-013, GDD §12.3 diagram,
# TDD §16/§29, SYS-008 / TASK-030).
#
# State machine (TDD §16, normative):
#   LOADING  → PLAYING    level valid + board presented (start_level)
#   LOADING  → (held)     parse/validation error — errors surface via
#                        load_errors(); the Retry card (GDD §6.5) is a Phase 5
#                        presentation that reads them (the §29 State enum has
#                        no LOAD_FAILED member — CR-016 records the reading)
#   PLAYING  → RESOLVING valid escape about to commit (input locks, GDD §3.4)
#   PLAYING  → PLAYING    blocked tap: move_failed feedback only (R4 inert)
#   RESOLVING → WON       living count 0 (R8)
#   RESOLVING → DEADLOCKED R9 true post-resolution
#   RESOLVING → PLAYING  settled, no end condition
#   PLAYING/RESOLVING → PAUSED  focus loss / pause button (TDD §16)
#   PAUSED   → PLAYING   resume
#   PLAYING/PAUSED/DEADLOCKED → EXIT  quit to map; attempt discarded, so the
#                        undo stack dies with the model (GDD §3.9 "restart and
#                        level exit clear the stack"). The Deadlock screen's Map
#                        button (FSD §18/§21) drives DEADLOCKED → EXIT.
#
# Input discipline: on_bird_tapped is accepted ONLY in PLAYING; taps arriving
# in any other state are dropped, never queued (GDD §3.4, FSD §32 — T41's
# resolution-window locking is enforced here at logic level; the ≤550 ms
# presentation window lands in Phase 5). Logic timing is instant: RESOLVING is
# passed through atomically (GDD §3.6 — animation never feeds back into rules).
#
# undo()/restart() are available in PLAYING and DEADLOCKED only (TDD §16);
# restart() applies the FR-045 confirmation rule via
# restart_requires_confirmation() — the modal itself is UI (FSD §20).
#
# The controller performs no rules logic: every question about the board goes
# through GridModel (AGENTS §5 — one rules home). It translates model signals
# into FSM state + HUD payloads (TDD §28: state_changed/level_loaded/hud_updated
# are the UI contract; all payloads are value types).

class_name GameController
extends Node

signal state_changed(state: int)
signal level_loaded(level: LevelData)
signal hud_updated(moves: int, living: int, total: int)

enum State { LOADING, PLAYING, RESOLVING, WON, DEADLOCKED, PAUSED, EXIT }

var _levels: LevelManager
var _model: GridModel = null
var _level: LevelData = null
var _state: int = State.LOADING
var _load_errors: Array = []


func _init(levels: LevelManager = null) -> void:
	_levels = levels if levels != null else LevelManager.new()


# --- Queries (views/tests read state through these; no external writes) --------


func state() -> int:
	return _state


func model() -> GridModel:
	return _model


func level() -> LevelData:
	return _level


## Load failures for the Retry card (GDD §6.5; empty on success).
func load_errors() -> Array:
	return _load_errors.duplicate()


# --- FSM drivers (TDD §16/§29) ---------------------------------------------------


## Loads `level_id` through LevelManager and starts a fresh attempt. Unknown/
## invalid levels hold the FSM in LOADING with the failure recorded in
## load_errors() — the gameplay screen renders the Retry card from it instead
## of crashing (TDD §15, GDD §6.5). Calling this again from any state starts a
## new attempt (Replay/Next path, FSD §21/§23).
func start_level(level_id: String) -> void:
	_state = State.LOADING
	_model = null
	_level = null
	_load_errors = []
	var lvl := _levels.load_level(level_id)
	if lvl == null:
		_load_errors.append("E-003: level '%s' could not be loaded" % level_id)
		return
	_level = lvl
	_model = GridModel.new(lvl)
	_set_state(State.PLAYING)
	level_loaded.emit(lvl)
	_emit_hud()


## Player tap (InputHandler → GameController, TDD §19/§28). Accepted ONLY in
## PLAYING; everything else is dropped (GDD §3.4). A living-bird guard makes
## stale taps (already-escaped bird) inert. Blocked taps stay in PLAYING with
## the model's move_failed feedback; successful taps pass through RESOLVING to
## the post-commit outcome (WON / DEADLOCKED / PLAYING).
func on_bird_tapped(bird_id: int) -> void:
	if _model == null or _state != State.PLAYING:
		return
	if _model.get_bird(bird_id).is_empty():
		return  # stale tap (bird no longer living) — dropped, not queued
	if not _model.has_valid_escape(bird_id):
		# R4 feedback path: try_escape re-validates and emits move_failed; the
		# board does not change and the FSM never leaves PLAYING (TDD §16).
		_model.try_escape(bird_id)
		return
	_set_state(State.RESOLVING)
	_model.try_escape(bird_id)
	_emit_hud()
	_settle()


## Pops one snapshot (FR-010/AC-U). Available in PLAYING and DEADLOCKED only;
## DEADLOCKED → PLAYING on success (TDD §16). Returns false at an empty stack
## (no side effects — T14).
func undo() -> bool:
	if _model == null or _state not in [State.PLAYING, State.DEADLOCKED]:
		return false
	if not _model.undo():
		return false
	_set_state(State.PLAYING)
	_emit_hud()
	return true


## Restores the initial state, clears the undo stack (FR-011) and returns to
## PLAYING. Available in PLAYING and DEADLOCKED only; during a real resolution
## window the input layer holds restarts (GDD §16.4 — logic window is atomic
## here, so the guard is the state check itself).
func restart() -> void:
	if _model == null or _state not in [State.PLAYING, State.DEADLOCKED]:
		return
	_model.restart()
	_set_state(State.PLAYING)
	_emit_hud()


## FR-045/FSD §20: the confirmation modal is shown only when ≥1 move was made.
## After undoing back to move 0 the confirmation disappears again.
func restart_requires_confirmation() -> bool:
	return _model != null and _model.moves() >= 1


## Focus loss / pause button (TDD §16). The Pause overlay is UI (FSD §21);
## tween suspension on app suspend is Phase 5 AnimationCoordinator scope.
func pause() -> void:
	if _state == State.PLAYING or _state == State.RESOLVING:
		_set_state(State.PAUSED)


func resume() -> void:
	if _state == State.PAUSED:
		_set_state(State.PLAYING)


## Quit to map (GDD §6.x back navigation). The attempt is discarded with its
## model — in-progress boards are never persisted (GDD §14.1).
func exit_to_map() -> void:
	if _state in [State.PLAYING, State.PAUSED, State.DEADLOCKED]:
		_set_state(State.EXIT)


# --- Internals -------------------------------------------------------------------


## Post-commit outcome (TDD §16): win first, then deadlock, else settle back
## to PLAYING. Mirrors GridModel's end-condition order (FSD §14 step 6).
func _settle() -> void:
	if _model.living_count() == 0:
		_set_state(State.WON)
	elif _model.is_deadlocked():
		_set_state(State.DEADLOCKED)
	else:
		_set_state(State.PLAYING)


func _emit_hud() -> void:
	if _model != null:
		hud_updated.emit(_model.moves(), _model.living_count(), _model.total_birds())


func _set_state(next: int) -> void:
	if _state == next:
		return
	_state = next
	state_changed.emit(next)
