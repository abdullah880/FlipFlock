# log.gd — Log wrapper (TDD §36): levels DEBUG/INFO/WARN/ERROR.
# DEBUG is compiled out of release except WARN+; file logging on desktop dev only.
# Autoloaded as `Log` in project.godot.

extends Node


enum Level { DEBUG, INFO, WARN, ERROR }


const _RELEASE_MIN_LEVEL := Level.WARN
const _DEV_MIN_LEVEL := Level.DEBUG


var _min_level: int = _DEV_MIN_LEVEL
var _file_logging: bool = false
var _file_path: String = ""
var _file: FileAccess


func _init() -> void:
	# In exported (release) builds, drop DEBUG/INFO; in editor/dev headless runs, keep all.
	if OS.has_feature("editor") or OS.has_feature("debug"):
		_min_level = _DEV_MIN_LEVEL
	else:
		_min_level = _RELEASE_MIN_LEVEL
	# File logging is desktop-dev-only (TDD §36).
	if OS.has_feature("editor") and OS.has_feature("linux"):
		enable_file_logging()


## Enables writing log lines to user://logs/flipflock.log (desktop dev only).
func enable_file_logging() -> void:
	if _file_logging:
		return
	var dir := "user://logs"
	DirAccess.make_dir_recursive_absolute(dir)
	_file_path = "%s/flipflock.log" % dir
	_file = FileAccess.open(_file_path, FileAccess.WRITE)
	if _file == null:
		push_warning("Log: could not open log file at %s" % _file_path)
	else:
		_file_logging = true


func debug(msg: String) -> void:
	_emit(Level.DEBUG, msg)


func info(msg: String) -> void:
	_emit(Level.INFO, msg)


func warn(msg: String) -> void:
	_emit(Level.WARN, msg)


func error(msg: String) -> void:
	_emit(Level.ERROR, msg)


func _emit(level: int, msg: String) -> void:
	if level < _min_level:
		return
	var prefix := "FlipFlock"
	match level:
		Level.DEBUG:
			print_debug("[%s] %s" % [prefix, msg])
		Level.INFO:
			print("[%s] %s" % [prefix, msg])
		Level.WARN:
			push_warning("%s: %s" % [prefix, msg])
		Level.ERROR:
			push_error("%s: %s" % [prefix, msg])
	if _file_logging and _file != null:
		_file.store_line("[%s] %s" % [level_to_string(level), msg])
		_file.flush()


static func level_to_string(level: int) -> String:
	match level:
		Level.DEBUG:
			return "DEBUG"
		Level.INFO:
			return "INFO"
		Level.WARN:
			return "WARN"
		_:
			return "ERROR"


# Test hooks: expose the configured minimum level for assertions.
func get_min_level() -> int:
	return _min_level
