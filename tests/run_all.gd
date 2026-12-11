# run_all.gd — CI/test entry point (TDD §23, TEST_PLAN §22 gate 1).
# Usage:   godot --headless --path . -s tests/run_all.gd
# Reads options from .gutconfig.json (dirs=tests/, prefix=test_), runs the full
# GUT suite, and exits 0 on success / 1 on any failure or error
# (GutRunner._handle_quit translates fail counts into the process exit code).
#
# The wait-for-main-loop pattern mirrors GUT's own gut_cmdln.gd entry: the CLI
# node must join the tree before it can resolve get_tree() during _run_tests.

extends SceneTree


const GUT_CLI := "res://addons/gut/cli/gut_cli.gd"


func _init() -> void:
	var max_iter := 20
	var iter := 0
	# Not seen this wait more than 1 (per gut_cmdln.gd).
	while Engine.get_main_loop() == null and iter < max_iter:
		await create_timer(0.01).timeout
		iter += 1

	if Engine.get_main_loop() == null:
		push_error("Main loop did not start in time.")
		quit(1)
		return

	var cli = load(GUT_CLI).new()
	get_root().add_child(cli)
	cli.main()
