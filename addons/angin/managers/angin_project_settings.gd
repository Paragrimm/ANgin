@tool
class_name ANginProjectSettings
extends RefCounted
## ANgin Project Settings
##
## Central place for all ANgin related settings.
## Settings are saved in: res://angin.cfg (ConfigFile-Format) - will be configurable later on

# region Constants

const SETTING_PREFIX: String = "angin/"
const CONFIG_PATH: String = "res://angin.cfg"

## Game Settings
const SETTING_GAME_DEFINITION_PATH: String = "angin/game/definition_path"
const SETTING_GAME_TYPES_PATH: String = "angin/game/types_config_path"

## Graph Settings
const SETTING_GRAPH_NODE_TYPES_PATH: String = "angin/graph/node_types_config_path"

## Logging Settings
const SETTING_LOG_MIN_LEVEL: String = "angin/logging/min_level"

## Editor Settings
const SETTING_EDITOR_HIDE_WELCOME_SCREEN: String = "angin/editor/hide_welcome_screen"

## Default Config Paths
const DEFAULT_GRAPH_NODE_TYPES_PATH: String = "res://addons/angin/_defaults/default_graph_node_types.tres"
const DEFAULT_GAME_TYPES_PATH: String = "res://addons/angin/_defaults/default_game_types.tres"
const DEFAULTS_DIRECTORY: String = "res://addons/angin/_defaults"

## Default values for all settings (einzige Quelle der Wahrheit für Defaults)
const _DEFAULTS: Dictionary = {
	"angin/game/definition_path": "",
	"angin/game/types_config_path": "",
	"angin/graph/node_types_config_path": "",
	"angin/logging/min_level": 0,
	"angin/editor/hide_welcome_screen": false,
}

# endregion

# region Static Variables

static var _config: ConfigFile = null
static var _graph_node_types_definition: ANginGraphNodeTypesDefinition
static var _game_types_config: ANginGameTypesConfig
static var _initialized: bool = false

# endregion

# region Public Static Methods


## Loads (or creates) the angin.cfg and initializes all settings.
static func register_all() -> void:
	# Also checks _config != null, because static variables can retain _initialized = true
	# after a plugin reload while _config itself may have been garbage-collected.
	if _initialized and _config != null:
		return
	_initialized = false
	_config = ConfigFile.new()
	var err := _config.load(CONFIG_PATH)
	if err != OK:
		# Datei existiert noch nicht — mit Defaults befüllen und speichern
		_write_defaults()
		_config.save(CONFIG_PATH)
		_log_info("Created %s with default settings" % CONFIG_PATH)
	else:
		# Datei existiert — neu hinzugekommene Keys ergänzen
		_backfill_defaults()
	_initialized = true


## Stellt sicher, dass alle Default-Definitionen (.tres Dateien) existieren
static func ensure_default_definitions() -> void:
	if not Engine.is_editor_hint():
		return
	_ensure_defaults_directory()
	_ensure_graph_node_types_definition()
	_ensure_game_types_config()


## Liest den Wert eines Settings aus der angin.cfg
static func get_setting(path: String, default: Variant = null) -> Variant:
	if not _config:
		return default
	var parts := _parse_path(path)
	return _config.get_value(parts[0], parts[1], default)


## Schreibt den Wert eines Settings in die angin.cfg (ohne zu speichern)
static func set_setting(path: String, value: Variant) -> void:
	if not _config:
		return
	var parts := _parse_path(path)
	_config.set_value(parts[0], parts[1], value)


## Prüft ob ein Setting in der angin.cfg vorhanden ist
static func has_setting(path: String) -> bool:
	if not _config:
		return false
	var parts := _parse_path(path)
	return _config.has_section_key(parts[0], parts[1])


## Speichert die angin.cfg auf Disk
static func save() -> void:
	if _config:
		_config.save(CONFIG_PATH)


## Loads the GraphNodeTypes definition (cached)
static func get_graph_node_types_definition() -> ANginGraphNodeTypesDefinition:
	if _graph_node_types_definition:
		return _graph_node_types_definition

	var path: String = get_setting(SETTING_GRAPH_NODE_TYPES_PATH, "")

	if not path.is_empty() and ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is ANginGraphNodeTypesDefinition:
			_graph_node_types_definition = loaded
			return _graph_node_types_definition
		else:
			_log_warn(
				(
					"GraphNodeTypesDefinition at '%s' is not a valid ANginGraphNodeTypesDefinition"
					% path
				)
			)

	if ResourceLoader.exists(DEFAULT_GRAPH_NODE_TYPES_PATH):
		var loaded := load(DEFAULT_GRAPH_NODE_TYPES_PATH)
		if loaded is ANginGraphNodeTypesDefinition:
			_graph_node_types_definition = loaded
			_log_info("Loaded GraphNodeTypesDefinition from default path")
			return _graph_node_types_definition

	_log_warn("GraphNodeTypesDefinition not found, using in-memory default")
	_graph_node_types_definition = ANginGraphNodeTypesDefinition.create_default()
	return _graph_node_types_definition


## Loads the GameTypes configuration (cached)
static func get_game_types_config() -> ANginGameTypesConfig:
	if _game_types_config:
		return _game_types_config

	var path: String = get_setting(SETTING_GAME_TYPES_PATH, "")

	if not path.is_empty() and ResourceLoader.exists(path):
		var loaded := load(path)
		if loaded is ANginGameTypesConfig:
			_game_types_config = loaded
			return _game_types_config
		else:
			_log_warn("GameTypesConfig at '%s' is not a valid ANginGameTypesConfig" % path)

	if ResourceLoader.exists(DEFAULT_GAME_TYPES_PATH):
		var loaded := load(DEFAULT_GAME_TYPES_PATH)
		if loaded is ANginGameTypesConfig:
			_game_types_config = loaded
			_log_info("Loaded GameTypesConfig from default path")
			return _game_types_config

	_log_warn("GameTypesConfig not found, using in-memory default")
	_game_types_config = ANginGameTypesConfig.create_default()
	return _game_types_config


## Invalidiert den Cache (bei Änderungen an den Definition-Dateien)
static func invalidate_cache() -> void:
	_graph_node_types_definition = null
	_game_types_config = null


## Validates all loaded definitions
static func validate_definitions() -> bool:
	var valid := true

	var graph_def := get_graph_node_types_definition()
	if graph_def:
		for type_def in graph_def.types:
			if not type_def.is_valid():
				_log_warn("Invalid GraphNodeTypeDefinition: %s" % type_def.id)
				valid = false
	else:
		_log_error("GraphNodeTypesDefinition is null")
		valid = false

	var game_config := get_game_types_config()
	if game_config:
		for type_config in game_config.types:
			if type_config and not type_config.is_valid():
				_log_warn("Invalid GameTypeConfig: %s" % type_config.id)
				valid = false
	else:
		_log_error("GameTypesConfig is null")
		valid = false

	return valid


# endregion

# region Private Static Methods - Config


## Parst einen Setting-Pfad in [section, key]
## "angin/game/definition_path" → ["game", "definition_path"]
static func _parse_path(path: String) -> Array[String]:
	var stripped := path.trim_prefix(SETTING_PREFIX)
	var slash_idx := stripped.find("/")
	if slash_idx == -1:
		return ["general", stripped]
	var result: Array[String] = [stripped.left(slash_idx), stripped.substr(slash_idx + 1)]
	return result


## Schreibt alle Defaults in _config (für neue Datei).
## Versucht dabei, bestehende Werte aus den alten ProjectSettings zu migrieren.
static func _write_defaults() -> void:
	for path: String in _DEFAULTS:
		var parts := _parse_path(path)
		var value: Variant = _DEFAULTS[path]
		if ProjectSettings.has_setting(path):
			value = ProjectSettings.get_setting(path)
		_config.set_value(parts[0], parts[1], value)


## Ergänzt fehlende Keys mit ihren Defaults (für bestehende Datei nach Updates)
static func _backfill_defaults() -> void:
	var added := false
	for path: String in _DEFAULTS:
		if not has_setting(path):
			var parts := _parse_path(path)
			_config.set_value(parts[0], parts[1], _DEFAULTS[path])
			added = true
	if added:
		_config.save(CONFIG_PATH)


# endregion

# region Private Static Methods - Default Config Initialization


static func _ensure_defaults_directory() -> void:
	if not DirAccess.dir_exists_absolute(DEFAULTS_DIRECTORY):
		var dir := DirAccess.open("res://addons/angin")
		if dir:
			var error := dir.make_dir("_defaults")
			if error == OK:
				_log_info("Created _defaults directory")
			else:
				_log_error("Failed to create _defaults directory: %s" % error_string(error))


static func _ensure_graph_node_types_definition() -> void:
	if not ResourceLoader.exists(DEFAULT_GRAPH_NODE_TYPES_PATH):
		var default_def := ANginGraphNodeTypesDefinition.create_default()
		var error := ResourceSaver.save(default_def, DEFAULT_GRAPH_NODE_TYPES_PATH)
		if error == OK:
			_log_info(
				"Created default GraphNodeTypesDefinition at %s" % DEFAULT_GRAPH_NODE_TYPES_PATH
			)
		else:
			_log_error(
				"Failed to create default GraphNodeTypesDefinition: %s" % error_string(error)
			)
			return

	var current_path: String = get_setting(SETTING_GRAPH_NODE_TYPES_PATH, "")
	if current_path.is_empty():
		set_setting(SETTING_GRAPH_NODE_TYPES_PATH, DEFAULT_GRAPH_NODE_TYPES_PATH)
		save()
		_log_info("Set default GraphNodeTypesDefinition path in angin.cfg")


static func _ensure_game_types_config() -> void:
	if not ResourceLoader.exists(DEFAULT_GAME_TYPES_PATH):
		var default_config := ANginGameTypesConfig.create_default()
		var error := ResourceSaver.save(default_config, DEFAULT_GAME_TYPES_PATH)
		if error == OK:
			_log_info("Created default GameTypesConfig at %s" % DEFAULT_GAME_TYPES_PATH)
		else:
			_log_error("Failed to create default GameTypesConfig: %s" % error_string(error))
			return

	var current_path: String = get_setting(SETTING_GAME_TYPES_PATH, "")
	if current_path.is_empty():
		set_setting(SETTING_GAME_TYPES_PATH, DEFAULT_GAME_TYPES_PATH)
		save()
		_log_info("Set default GameTypesConfig path in angin.cfg")


# endregion

# region Private Static Methods - Logging


static func _log_info(message: String) -> void:
	if ClassDB.class_exists("ANginLog"):
		ANginLog.info([message])
	else:
		print("[ANginProjectSettings] INFO: ", message)


static func _log_warn(message: String) -> void:
	if ClassDB.class_exists("ANginLog"):
		ANginLog.warn([message])
	else:
		push_warning("[ANginProjectSettings] WARN: " + message)


static func _log_error(message: String) -> void:
	if ClassDB.class_exists("ANginLog"):
		ANginLog.error([message])
	else:
		push_error("[ANginProjectSettings] ERROR: " + message)

# endregion
