# main.gd — application entry point (main.tscn root script, Phase 0).
# Phase 0 scope: verified boot + foundation-smoke logging only.
# ScreenManager, screens, and services arrive with Phase 5/6 (TDD §20).

extends Node2D


func _ready() -> void:
	Log.info("Flip Flock booted — phase 0 foundation (main scene ready).")
	var flag_audit := FeatureFlags.enabled_flags()
	if not flag_audit.is_empty():
		push_error("MVP violation: Post-MVP feature flags enabled at boot: %s" % str(flag_audit))
	# Phase 0 has no screens yet; exit cleanly so headless verification terminates.
	if OS.has_feature("debug") and OS.get_cmdline_user_args().has("--quit-after-boot"):
		get_tree().quit()
