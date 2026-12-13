# gdlint: disable=max-public-methods
# test_game_controller.gd — Phase 2 GameController FSM suite (DEC-013,
# SYS-008 / TASK-030 / TDD §16). Verifies the scripted state transitions of the
# gameplay FSM, the input-lock semantics (taps dropped outside PLAYING), the
# deadlock recovery paths (undo/restart), the FR-045 restart-confirmation
# rule, and the T23 integration loop: load → escape → wave → win with signals
# firing in the documented order and the HUD payload accurate throughout
# (FSD §14, TDD §13/§28).

extends GutTest

const FIXTURE_ROOT := "user://p2_gc_fixtures"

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

# GDD §3.7 Example 3 pattern: a facing pair plus one clear escape — the escape
# leaves the pair deadlocked (reachable mid-level state, FSD §18).
const DEADLOCK_ENTITIES := [
	{"id": 1, "type": "standard", "row": 0, "col": 0, "dir": "R"},
	{"id": 2, "type": "standard", "row": 0, "col": 2, "dir": "L"},
	{"id": 3, "type": "standard", "row": 2, "col": 1, "dir": "U"},
]

# --- Shared fixtures -------------------------------------------------------------


func _level_dict(id: String, index: int, entities: Array) -> Dictionary:
	var d := CANONICAL.duplicate(true)
	d["id"] = id
	d["index"] = index
	d["name"] = "Fixture %s" % id
	d["entities"] = entities
	return d


func _write_fixtures() -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE_ROOT)
	var path := "%s/w1.json" % FIXTURE_ROOT
	var f := FileAccess.open(path, FileAccess.WRITE)
	assert_not_null(f, "fixture write failed: %s" % path)
	if f != null:
		f.store_string(
			JSON.stringify(
				[
					_level_dict("w1_04", 4, CANONICAL["entities"]),
					_level_dict("w1_05", 5, DEADLOCK_ENTITIES)
				]
			)
		)
		f.close()


func _controller() -> GameController:
	_write_fixtures()
	var gc := GameController.new(LevelManager.new(FIXTURE_ROOT))
	add_child_autofree(gc)
	return gc


## Captures state_changed / level_loaded / hud_updated into shared containers.
## hud tuples are [moves, living, total] arrays (comparable with assert_eq).
func _wire(gc: GameController, states: Array, huds: Array, loaded: Array) -> void:
	gc.state_changed.connect(func(s): states.append(s))
	gc.level_loaded.connect(func(lvl): loaded.append(lvl.id))
	gc.hud_updated.connect(func(m, l, t): huds.append([m, l, t]))


# --- LOADING → PLAYING ------------------------------------------------------------


func test_fsm_start_level_loads_into_playing() -> void:
	var gc := _controller()
	var states: Array = []
	var huds: Array = []
	var loaded: Array = []
	_wire(gc, states, huds, loaded)
	assert_eq(gc.state(), GameController.State.LOADING, "entry state is LOADING (TDD §16)")
	gc.start_level("w1_04")
	assert_eq(gc.state(), GameController.State.PLAYING, "level valid → PLAYING")
	assert_eq(states, [GameController.State.PLAYING], "state_changed fired once")
	assert_eq(loaded, ["w1_04"], "level_loaded carries the LevelData")
	assert_eq(huds, [[0, 4, 4]], "HUD starts at Rescued 0 / 4")
	assert_eq(gc.model().state_key(), "1:R;2:D;3:U;4:L;", "model constructed for the attempt")


func test_fsm_unknown_level_holds_loading_with_errors() -> void:
	var gc := _controller()
	var loaded: Array = []
	gc.level_loaded.connect(func(lvl): loaded.append(lvl.id))
	gc.start_level("w9_99")
	assert_eq(
		gc.state(),
		GameController.State.LOADING,
		"failed load holds LOADING (Retry card reads load_errors, GDD §6.5)"
	)
	assert_eq(loaded.size(), 0, "level_loaded never fires for an unloadable id")
	assert_true(gc.load_errors().size() > 0, "failure recorded for the Phase 5 Retry card")
	assert_eq(gc.model(), null, "no model exists for a failed attempt")


# --- PLAYING: blocked tap feedback, valid escape cycle -----------------------------


func test_fsm_blocked_tap_stays_playing() -> void:
	var gc := _controller()
	gc.start_level("w1_04")
	var states: Array = []
	gc.state_changed.connect(func(s): states.append(s))
	var failures: Array = []
	gc.model().move_failed.connect(func(id, at): failures.append(id))
	assert_false(gc.model().has_valid_escape(1), "bird 1 is blocked by bird 2 (T03 board)")
	gc.on_bird_tapped(1)
	assert_eq(
		gc.state(), GameController.State.PLAYING, "blocked tap: feedback only, FSM stays (TDD §16)"
	)
	assert_eq(states.size(), 0, "no state transitions for a blocked tap")
	assert_eq(failures, [1], "move_failed feedback forwarded from the model")
	assert_eq(gc.model().moves(), 0, "R4 inert — no move recorded")


func test_fsm_valid_escape_passes_through_resolving() -> void:
	var gc := _controller()
	var states: Array = []
	var huds: Array = []
	_wire(gc, states, huds, [])
	gc.start_level("w1_04")
	gc.on_bird_tapped(2)
	assert_eq(
		states,
		[
			GameController.State.PLAYING,
			GameController.State.RESOLVING,
			GameController.State.PLAYING,
		],
		"commit locks input (RESOLVING), settles back to PLAYING"
	)
	assert_eq(huds, [[0, 4, 4], [1, 3, 4]], "HUD updates after the committed escape")
	assert_eq(gc.state(), GameController.State.PLAYING)


# --- T23: full gameplay loop — load → escape → wave → win -------------------------


func test_t23_full_loop_signals_in_order_hud_accurate() -> void:
	var gc := _controller()
	var states: Array = []
	var huds: Array = []
	var loaded: Array = []
	_wire(gc, states, huds, loaded)
	var order: Array = []

	# GDD §3.7 Example 1 scripted play: blocked tap on A first (teaching beat),
	# then B↓, C↑, D←, then A after its final wave rotation.
	gc.start_level("w1_04")
	var model := gc.model()
	model.bird_escaped.connect(func(id): order.append("bird_escaped"))
	model.rotation_applied.connect(func(ch): order.append("rotation_applied"))
	model.move_failed.connect(func(id, at): order.append("move_failed"))
	model.board_cleared.connect(func(): order.append("board_cleared"))
	model.deadlock_reached.connect(func(): order.append("deadlock_reached"))

	gc.on_bird_tapped(1)  # blocked — A faces bird 2
	assert_false(gc.model().has_valid_escape(1), "sanity: A still blocked after feedback")
	gc.on_bird_tapped(2)  # B↓
	gc.on_bird_tapped(3)  # C↑ (empty wave)
	gc.on_bird_tapped(4)  # D← (rotates A to L)
	gc.on_bird_tapped(1)  # A escapes last → win

	assert_eq(
		order,
		[
			"move_failed",
			"bird_escaped",
			"rotation_applied",
			"bird_escaped",
			"bird_escaped",
			"rotation_applied",
			"bird_escaped",
			"board_cleared",
		],
		"documented order per FSD §14 (bird_escaped → rotation_applied → end condition)"
	)
	assert_eq(
		states,
		[
			GameController.State.PLAYING,
			GameController.State.RESOLVING,
			GameController.State.PLAYING,
			GameController.State.RESOLVING,
			GameController.State.PLAYING,
			GameController.State.RESOLVING,
			GameController.State.PLAYING,
			GameController.State.RESOLVING,
			GameController.State.WON,
		],
		"every escape passes RESOLVING; blocked tap adds none"
	)
	assert_eq(
		huds,
		[[0, 4, 4], [1, 3, 4], [2, 2, 4], [3, 1, 4], [4, 0, 4]],
		"HUD payload accurate after load and every escape"
	)
	assert_eq(gc.state(), GameController.State.WON, "R8 drives the FSM to WON")
	assert_eq(BoardView.hud_text(gc.model()), "Rescued 4 / 4", "HUD text at win (FR-012)")
	assert_true(loaded.has("w1_04"), "level_loaded fired exactly once for the attempt")


func test_fsm_win_is_terminal_for_the_attempt() -> void:
	var gc := _controller()
	gc.start_level("w1_04")
	for bird_id in [2, 3, 4, 1]:
		gc.on_bird_tapped(bird_id)
	assert_eq(gc.state(), GameController.State.WON)
	assert_false(gc.undo(), "undo unavailable after a win (TDD §16)")
	var states: Array = []
	gc.state_changed.connect(func(s): states.append(s))
	gc.restart()
	assert_eq(states.size(), 0, "restart is a no-op after a win (Replay goes through start_level)")
	gc.on_bird_tapped(3)
	assert_eq(gc.state(), GameController.State.WON, "taps after the win are dropped")


# --- DEADLOCKED: undo / restart recovery (TDD §16, FSD §18) -----------------------


func test_fsm_deadlock_recovery_via_undo_and_restart() -> void:
	var gc := _controller()
	var states: Array = []
	gc.state_changed.connect(func(s): states.append(s))
	gc.start_level("w1_05")
	var key0 := gc.model().state_key()
	gc.on_bird_tapped(3)  # X escapes; the facing pair is deadlocked (T16 board)
	assert_eq(gc.state(), GameController.State.DEADLOCKED, "R9 drives RESOLVING → DEADLOCKED")
	assert_eq(states[-1], GameController.State.DEADLOCKED)

	assert_true(gc.undo(), "undo is available in DEADLOCKED (primary action, FSD §18)")
	assert_eq(gc.state(), GameController.State.PLAYING, "DEADLOCKED → PLAYING via undo")
	assert_eq(gc.model().state_key(), key0, "board restored byte-exactly")

	gc.on_bird_tapped(3)  # reach deadlock again (allowed play)
	assert_eq(gc.state(), GameController.State.DEADLOCKED)
	gc.restart()
	assert_eq(gc.state(), GameController.State.PLAYING, "DEADLOCKED → PLAYING via restart")
	assert_eq(gc.model().state_key(), key0, "restart restores the initial level state")
	assert_eq(gc.model().moves(), 0, "moves reset")
	assert_false(gc.model().can_undo(), "restart cleared the undo stack")


func test_fsm_exit_to_map_from_deadlock() -> void:
	var gc := _controller()
	gc.start_level("w1_05")
	gc.on_bird_tapped(3)
	assert_eq(gc.state(), GameController.State.DEADLOCKED)
	gc.exit_to_map()  # the Deadlock screen's Map button (FSD §18/§21)
	assert_eq(gc.state(), GameController.State.EXIT, "attempt discarded on quit to map")
	assert_false(gc.undo(), "no undo after exit")
	gc.on_bird_tapped(1)
	assert_eq(gc.state(), GameController.State.EXIT, "taps dropped after exit")


# --- FR-045 restart confirmation rule ----------------------------------------------


func test_fsm_restart_confirmation_only_after_moves() -> void:
	var gc := _controller()
	gc.start_level("w1_04")
	assert_false(gc.restart_requires_confirmation(), "zero moves → no confirmation (FR-045)")
	gc.on_bird_tapped(2)
	assert_true(gc.restart_requires_confirmation(), "≥1 move → confirmation modal required")
	assert_true(gc.undo(), "undo back to move 0")
	assert_false(gc.restart_requires_confirmation(), "confirmation disappears again at 0 moves")


func test_fsm_restart_resumes_play_from_initial_state() -> void:
	var gc := _controller()
	gc.start_level("w1_04")
	var key0 := gc.model().state_key()
	gc.on_bird_tapped(2)
	gc.on_bird_tapped(3)
	var states: Array = []
	gc.state_changed.connect(func(s): states.append(s))
	gc.restart()
	assert_eq(gc.state(), GameController.State.PLAYING)
	assert_eq(gc.model().state_key(), key0, "restart = initial state (FR-011)")
	assert_false(gc.model().can_undo(), "undo stack cleared (GDD §3.9)")
	gc.on_bird_tapped(2)  # fully playable after restart
	assert_eq(gc.model().moves(), 1, "board accepts input again")


# --- PAUSED / EXIT: input lock and resume ------------------------------------------


func test_fsm_pause_resume_and_exit_lifecycle() -> void:
	var gc := _controller()
	gc.start_level("w1_04")
	gc.pause()
	assert_eq(gc.state(), GameController.State.PAUSED, "focus loss → PAUSED (TDD §16)")
	var states: Array = []
	gc.state_changed.connect(func(s): states.append(s))
	gc.on_bird_tapped(2)
	assert_eq(states.size(), 0, "taps while paused are dropped, not queued (GDD §3.4)")
	assert_eq(gc.model().moves(), 0, "paused board accepts no commits")
	gc.resume()
	assert_eq(gc.state(), GameController.State.PLAYING, "resume → PLAYING")
	gc.exit_to_map()
	assert_eq(gc.state(), GameController.State.EXIT, "quit to map discards the attempt")
	# Replay path from EXIT (Level Complete Replay / map re-entry, FSD §21).
	gc.start_level("w1_04")
	assert_eq(gc.state(), GameController.State.PLAYING, "start_level re-enters from EXIT")
	assert_eq(gc.model().moves(), 0, "fresh attempt after re-entry")


func test_fsm_taps_and_stale_ids_dropped_outside_playing() -> void:
	var gc := _controller()
	gc.on_bird_tapped(1)  # LOADING, no model yet
	assert_eq(gc.state(), GameController.State.LOADING, "tap during LOADING is a no-op")
	gc.start_level("w1_04")
	gc.on_bird_tapped(99)  # not a living bird — dropped without side effects
	assert_eq(gc.model().moves(), 0, "stale tap changes nothing")
	assert_eq(gc.state(), GameController.State.PLAYING)
