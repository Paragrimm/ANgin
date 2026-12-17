class_name ANginHistory
extends RefCounted
## ANgin History
##
## Records every player-driven graph connection at runtime (choice selections,
## hotspot interactions). Acts as a save state: persists to disk and can be
## replayed through the graph to deterministically restore context and position.

const SAVE_FILE_PATH: String = "user://angin_save.cfg"
const SECTION: String = "angin"
const KEY_CHAPTER_INDEX: String = "chapter_index"
const KEY_CONNECTIONS: String = "connections"
const KEY_CONTEXT: String = "context"
const KEY_INTERNAL_CONTEXT: String = "internal_context"

var _chapter_index: int = 0
var _connections: Array = []  # Array[Dictionary]


## Records a player-driven connection. Call this whenever the player makes
## an explicit navigation decision (choice click, hotspot interaction).
func record(connection: ANginGraphConnection) -> void:
	if not connection:
		return
	_connections.append({
		"from_node": str(connection.from_node),
		"from_port": connection.from_port,
		"to_node": str(connection.to_node),
		"to_port": connection.to_port,
	})


## Returns all recorded connections as an Array of Dictionaries.
func get_connections() -> Array:
	return _connections.duplicate()


## Returns the number of recorded connections.
func get_connection_count() -> int:
	return _connections.size()


## Returns the current chapter index stored in history.
func get_chapter_index() -> int:
	return _chapter_index


## Updates the chapter index (without clearing connections).
func set_chapter_index(index: int) -> void:
	_chapter_index = index


## Resets connections and sets the chapter index. Use on chapter transition.
func reset_chapter(index: int) -> void:
	_connections.clear()
	_chapter_index = index


## Clears all recorded data. Use when starting a new game.
func clear() -> void:
	_connections.clear()
	_chapter_index = 0


## Saves the history to disk. Includes a context snapshot for validation.
## Returns OK on success, or an error code on failure.
func save() -> Error:
	var config := ConfigFile.new()
	config.set_value(SECTION, KEY_CHAPTER_INDEX, _chapter_index)
	config.set_value(SECTION, KEY_CONNECTIONS, _connections)

	if ANgin.ChapterManager:
		config.set_value(
			SECTION, KEY_CONTEXT, ANgin.ChapterManager.get_context().duplicate(true)
		)
		config.set_value(
			SECTION, KEY_INTERNAL_CONTEXT,
			ANgin.ChapterManager.get_internal_context().duplicate(true)
		)

	var err := config.save(SAVE_FILE_PATH)
	if err != OK:
		ANginLog.warn(["ANginHistory: Failed to save to '%s': %s" % [SAVE_FILE_PATH, err]])
	return err


## Loads history from disk. Returns OK on success, error code otherwise.
func load() -> Error:
	var config := ConfigFile.new()
	var err := config.load(SAVE_FILE_PATH)
	if err != OK:
		ANginLog.warn(["ANginHistory: Failed to load from '%s': %s" % [SAVE_FILE_PATH, err]])
		return err
	_chapter_index = config.get_value(SECTION, KEY_CHAPTER_INDEX, 0)
	_connections = config.get_value(SECTION, KEY_CONNECTIONS, [])
	ANginLog.info(
		["ANginHistory: Loaded %d connections for chapter %d" % [_connections.size(), _chapter_index]]
	)
	return OK


## Returns the context snapshot stored in the save file (used for validation).
## Loads the file independently; does not affect the in-memory history.
func load_stored_context() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_FILE_PATH) != OK:
		return {}
	return config.get_value(SECTION, KEY_CONTEXT, {})


## Returns the internal_context snapshot stored in the save file.
func load_stored_internal_context() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_FILE_PATH) != OK:
		return {}
	return config.get_value(SECTION, KEY_INTERNAL_CONTEXT, {})


## Returns true if a save file exists on disk.
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_FILE_PATH)


## Deletes the save file from disk.
func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_FILE_PATH)
