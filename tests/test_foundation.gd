# gdlint: disable=max-public-methods
# test_foundation.gd — Phase 0 foundation tests (TASK-009 / TEST_PLAN §6).
# Covers: project settings contract, autoloads initialize, constants presence,
# direction data mapping (DATA_DICTIONARY §5), log wrapper behavior, feature
# flags all-off (T45 smoke / SYS-010), and the directory contract per TDD §10.

extends GutTest

# --- Project configuration -----------------------------------------------------


func test_project_boots_and_application_name() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/name"), "Flip Flock")


func test_viewport_matches_documented_design_resolution() -> void:
	assert_eq(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		GameConstants.DESIGN_WIDTH
	)
	assert_eq(
		ProjectSettings.get_setting("display/window/size/viewport_height"),
		GameConstants.DESIGN_HEIGHT
	)


func test_portrait_orientation_is_locked() -> void:
	# 1 = portrait in Godot's orientation enum.
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)


func test_stretch_mode_and_aspect() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand")


func test_main_scene_resolves() -> void:
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene")
	assert_ne(main_scene, "")
	assert_true(
		ResourceLoader.exists(main_scene), "main scene resource must resolve: %s" % main_scene
	)


# --- Autoloads -----------------------------------------------------------------


func test_log_autoload_exists() -> void:
	assert_not_null(Log, "Log autoload must initialize")


func test_feature_flags_autoload_exists() -> void:
	assert_not_null(FeatureFlags, "FeatureFlags autoload must initialize")


# --- GameConstants (TASK-003) ----------------------------------------------------


func test_documented_timing_constants_present() -> void:
	assert_eq(GameConstants.RESOLUTION_WINDOW_MAX_MS, 550.0)
	assert_eq(GameConstants.ESCAPE_ANIM_MS, 280.0)
	assert_eq(GameConstants.WAVE_ANIM_MS, 250.0)
	assert_eq(GameConstants.SETTLE_ANIM_MS, 20.0)
	assert_eq(GameConstants.BLOCKED_SHAKE_MS, 150.0)
	assert_eq(GameConstants.UNDO_CROSSFADE_MS, 120.0)
	assert_eq(GameConstants.UI_TRANSITION_MS, 180.0)


func test_solver_budgets_match_gdd_5_4() -> void:
	assert_eq(GameConstants.SOLVER_BUDGET_IN_GAME_MS, 2000)
	assert_eq(GameConstants.SOLVER_BUDGET_VALIDATION_MS, 10000)
	assert_eq(GameConstants.SOLVER_BUDGET_NIGHTLY_MS, 60000)


func test_board_bounds_match_data_dictionary() -> void:
	assert_eq(GameConstants.GRID_MIN_ROWS, 2)
	assert_eq(GameConstants.GRID_MAX_ROWS, 8)
	assert_eq(GameConstants.GRID_MIN_COLS, 2)
	assert_eq(GameConstants.GRID_MAX_COLS, 8)
	assert_eq(GameConstants.MAX_ENTITIES, 14)


func test_resolution_window_additive_budget() -> void:
	# escape + wave + settle = 550 exactly (FSD §34 / TDD §13 hard budget).
	assert_eq(
		GameConstants.ESCAPE_ANIM_MS + GameConstants.WAVE_ANIM_MS + GameConstants.SETTLE_ANIM_MS,
		GameConstants.RESOLUTION_WINDOW_MAX_MS
	)


# --- Directions (DATA_DICTIONARY §5) -----------------------------------------------


func test_direction_codes_chars_and_steps() -> void:
	assert_eq(Directions.to_char(Directions.UP), "U")
	assert_eq(Directions.to_char(Directions.RIGHT), "R")
	assert_eq(Directions.to_char(Directions.DOWN), "D")
	assert_eq(Directions.to_char(Directions.LEFT), "L")
	assert_eq(Directions.step(Directions.UP), Vector2i(-1, 0))
	assert_eq(Directions.step(Directions.RIGHT), Vector2i(0, 1))
	assert_eq(Directions.step(Directions.DOWN), Vector2i(1, 0))
	assert_eq(Directions.step(Directions.LEFT), Vector2i(0, -1))


func test_direction_roundtrip() -> void:
	for code in range(4):
		assert_eq(Directions.from_char(Directions.to_char(code)), code, "roundtrip code %d" % code)


func test_cw_rotation_math() -> void:
	# (dir + 1) mod 4 for every direction (DATA_DICTIONARY §5).
	assert_eq(Directions.rotate_cw(Directions.UP, 1), Directions.RIGHT)
	assert_eq(Directions.rotate_cw(Directions.RIGHT, 1), Directions.DOWN)
	assert_eq(Directions.rotate_cw(Directions.DOWN, 1), Directions.LEFT)
	assert_eq(Directions.rotate_cw(Directions.LEFT, 1), Directions.UP)
	# Full turn is identity.
	assert_eq(Directions.rotate_cw(Directions.UP, 4), Directions.UP)
	# Double birds (Post-MVP semantics) use delta 2.
	assert_eq(Directions.rotate_cw(Directions.UP, 2), Directions.DOWN)


func test_direction_input_validation_rejects_garbage() -> void:
	assert_eq(Directions.to_char(99), "")
	assert_eq(Directions.from_char("Z"), -1)
	assert_eq(Directions.rotate_cw(-1, 1), -1)
	assert_eq(Directions.rotate_cw(0, -1), -1)
	assert_false(Directions.is_valid(4))
	assert_false(Directions.is_valid(-1))


# --- Log wrapper (TDD §36) ---------------------------------------------------------


func test_log_levels_emit_and_min_level_visible() -> void:
	assert_true(Log.get_min_level() <= Log.Level.INFO)
	# Emitting at every level must not error/crash.
	Log.debug("foundation debug")
	Log.info("foundation info")
	Log.warn("foundation warn")
	Log.error("foundation error")
	assert_true(true)


# --- Feature flags (SYS-010 / T45 smoke) ---------------------------------------------


func test_all_post_mvp_flags_are_off() -> void:
	assert_eq(FeatureFlags.enabled_flags(), [])
	assert_false(FeatureFlags.is_enabled("hints"))
	assert_false(FeatureFlags.is_enabled("rewarded_ads"))
	assert_false(FeatureFlags.is_enabled("iap"))
	assert_false(FeatureFlags.is_enabled("analytics"))
	assert_false(FeatureFlags.is_enabled("compass_birds"))


func test_unknown_flag_query_defaults_false() -> void:
	assert_false(FeatureFlags.is_enabled("not_a_real_flag"))


# --- Directory contract (TDD §10) -----------------------------------------------------


func test_tdd_10_directory_structure_exists() -> void:
	var required_dirs := [
		"res://src/core",
		"res://src/gameplay",
		"res://src/ui/screens",
		"res://src/ui/widgets",
		"res://src/services",
		"res://src/assets/sprites",
		"res://src/assets/ui",
		"res://src/assets/fx",
		"res://src/assets/audio/music",
		"res://src/assets/audio/sfx",
		"res://src/assets/fonts",
		"res://src/data/levels",
		"res://src/tests",
	]
	for dir_path in required_dirs:
		assert_true(DirAccess.dir_exists_absolute(dir_path), "missing required dir: %s" % dir_path)


func test_no_post_mvp_service_modules_in_mvp_import_graph() -> void:
	# TDD §12 rule 6: Post-MVP modules must not exist in the MVP import graph.
	# Phase 0 asserts the stronger, simpler contract: the documented Post-MVP
	# module files (ad/iap/analytics managers) do not exist yet at all.
	var post_mvp_modules := [
		"res://src/services/ad_manager.gd",
		"res://src/services/iap_manager.gd",
		"res://src/services/analytics.gd",
	]
	for module_path in post_mvp_modules:
		assert_false(
			ResourceLoader.exists(module_path),
			"Post-MVP module must not exist in MVP: %s" % module_path
		)


# --- GUT harness self-check -----------------------------------------------------------


func test_harness_itself_runs_assertions() -> void:
	assert_true(true)
