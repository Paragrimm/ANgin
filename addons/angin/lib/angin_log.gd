@tool
class_name ANginLog
extends Logger
## ANgin Log
##
## Enhanced Logger with Log Levels, Godot 4.5 Logger integration,
## and visual styling for Editor/Runtime distinction.
##
## Usage:
##   ANginLog.info(["Message", variable])
##   ANginLog.debug(["Value:", some_value], 1)  # with indent
##   ANginLog.warn(["Missing config!"])
##   ANginLog.error(["Failed:", path])

# region Constants

enum Level { DEBUG = 0, INFO = 1, WARNING = 2, ERROR = 3 }

const LEVEL_LABELS: Dictionary = {
	Level.DEBUG: "DEBUG",
	Level.INFO: "INFO",
	Level.WARNING: "WARN",
	Level.ERROR: "ERROR",
}

## Icons for Editor/Runtime distinction
const ICON_EDITOR: String = "🔧"
const ICON_RUNTIME: String = "▶️"

# endregion

# region Static Variables

## Default minimum log level (overridden by ProjectSettings if set)
static var _min_level: Level = Level.DEBUG

## Singleton instance for Godot Logger registration
static var _instance: ANginLog

## Mutex for thread-safety
static var _mutex: Mutex = Mutex.new()

## Guards the Logger callbacks below. Printing from inside a Logger callback
## re-enters this same logger, so without the guard every engine error would
## loop until Godot's own re-entrancy cutoff kicks in.
static var _is_forwarding: bool = false

# endregion

# region Level Colors (using ANginTheme constants)


static func _get_level_color(level: Level) -> Color:
	match level:
		Level.DEBUG:
			return ANginTheme.COLOR_TEXT_LIGHT
		Level.INFO:
			return ANginTheme.COLOR_PRIMARY
		Level.WARNING:
			return ANginTheme.COLOR_ORANGE
		Level.ERROR:
			return ANginTheme.COLOR_ERROR
		_:
			return ANginTheme.COLOR_TEXT_LIGHT


# endregion

# region Initialization


static func initialize() -> void:
	if _instance:
		return
	_instance = ANginLog.new()
	OS.add_logger(_instance)
	_load_settings()


static func _load_settings() -> void:
	var value: int = ANginProjectSettings.get_setting(
		ANginProjectSettings.SETTING_LOG_MIN_LEVEL, Level.DEBUG
	)
	_min_level = value as Level


static func shutdown() -> void:
	if _instance:
		OS.remove_logger(_instance)
		_instance = null


# endregion

# region Public Logging Methods


## Log at DEBUG level
## @param args: Array of values to log (auto-converted to strings)
## @param indent_count: Number of tabs for visual hierarchy
static func debug(args: Array, indent_count: int = 0) -> void:
	_log_internal(Level.DEBUG, args, indent_count)


## Log at INFO level
## @param args: Array of values to log (auto-converted to strings)
## @param indent_count: Number of tabs for visual hierarchy
static func info(args: Array, indent_count: int = 0) -> void:
	_log_internal(Level.INFO, args, indent_count)


## Log at WARNING level
## @param args: Array of values to log (auto-converted to strings)
## @param indent_count: Number of tabs for visual hierarchy
static func warn(args: Array, indent_count: int = 0) -> void:
	_log_internal(Level.WARNING, args, indent_count)


## Log at ERROR level
## @param args: Array of values to log (auto-converted to strings)
## @param indent_count: Number of tabs for visual hierarchy
static func error(args: Array, indent_count: int = 0) -> void:
	_log_internal(Level.ERROR, args, indent_count)


## Set minimum log level at runtime
static func set_min_level(level: Level) -> void:
	_min_level = level


# endregion

# region Internal Logging


static func _log_internal(level: Level, args: Array, indent_count: int) -> void:
	# Check if level should be logged
	if level < _min_level:
		return

	_mutex.lock()

	var time: String = Time.get_time_string_from_system()
	var indent: String = "\t".repeat(indent_count)
	var icon: String = ICON_EDITOR if Engine.is_editor_hint() else ICON_RUNTIME
	var color: Color = _get_level_color(level)
	var color_hex: String = color.to_html(false)
	var level_label: String = LEVEL_LABELS[level]

	# Build message from array (no manual str() needed)
	var message_parts: PackedStringArray = PackedStringArray()
	for arg: Variant in args:
		message_parts.append(str(arg))
	var message: String = " ".join(message_parts)

	# Format: [ICON] [TIME] [LEVEL] [INDENT] MESSAGE
	var formatted: String = (
		"[color=#%s]%s [b]%s[/b] [%s][/color] %s%s"
		% [color_hex, icon, time, level_label, indent, message]
	)

	print_rich(formatted)

	_mutex.unlock()


# endregion

# region Godot Logger Virtual Methods (for internal Godot messages)


# _log_message is deliberately NOT overridden. It fires for every message printed
# to stdout - including the ones this class prints itself - so forwarding them here
# duplicated every log line and recursed until Godot cut it off. Godot's built-in
# logger already writes those messages, so there is nothing to forward.


func _log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	if _is_forwarding:
		return
	_is_forwarding = true

	var location: String = "%s:%d in %s" % [file.get_file(), line, function]
	var msg: String = rationale if rationale else code

	match error_type:
		Logger.ERROR_TYPE_ERROR, Logger.ERROR_TYPE_SCRIPT, Logger.ERROR_TYPE_SHADER:
			error([location, "-", msg])
		Logger.ERROR_TYPE_WARNING:
			warn([location, "-", msg])

	_is_forwarding = false

# endregion
