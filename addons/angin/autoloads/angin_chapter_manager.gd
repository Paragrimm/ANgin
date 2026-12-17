@tool
class_name ANginChapterManager
extends RefCounted
## ANgin Chapter Manager
##
## Manages the currently active chapter and provides navigation between chapters.

## Currently active chapter
## Note: Using Resource type to avoid circular dependency with ANginChapterDefinition
var current: Resource = null

## Index of the current chapter in the game's chapter list
var current_index: int = -1

var _runtime_context_active: bool = false
var _runtime_context: Dictionary[String, Variant] = {}
var _runtime_internal_context: Dictionary[String, Variant] = {}

const INTERNAL_CONTEXT_RUNTIME: String = "runtime"
const RUNTIME_STATE_KEY_CURRENT_LOCATION: String = "current_location"
const RUNTIME_STATE_KEY_CURRENT_NODE: String = "current_node"
const RUNTIME_STATE_KEY_CURRENT_SCENE: String = "current_scene"
const RUNTIME_STATE_KEY_CHAPTER: String = "chapter"


## Gets the name of the current chapter
func get_chapter_name() -> String:
	if not current:
		return ""
	return current.resource_name


## Gets the global context from the GameDefinition
func get_context() -> Dictionary[String, Variant]:
	if not ANgin.GameDefinition:
		return {}
	if _should_use_runtime_context():
		_ensure_runtime_context()
		return _runtime_context
	return ANgin.GameDefinition.context


## Gets the internal runtime/debug context from the GameDefinition
func get_internal_context() -> Dictionary[String, Variant]:
	if not ANgin.GameDefinition:
		return {}
	if _should_use_runtime_context():
		_ensure_runtime_context()
		return _runtime_internal_context
	return ANgin.GameDefinition.internal_context


## Returns both contexts in a save/load-friendly payload shape.
func get_context_payload() -> Dictionary[String, Variant]:
	return {
		"context": get_context().duplicate(true),
		"internal_context": get_internal_context().duplicate(true),
	}


## Starts an isolated runtime context session from the GameDefinition baseline or a saved payload.
func initialize_runtime_context(payload: Dictionary[String, Variant] = {}) -> void:
	if not ANgin.GameDefinition:
		reset_runtime_context()
		return

	_runtime_context = _duplicate_context_dictionary(
		payload.get("context", ANgin.GameDefinition.context)
	)
	_runtime_internal_context = _duplicate_context_dictionary(
		payload.get("internal_context", ANgin.GameDefinition.internal_context)
	)
	_runtime_context_active = true


## Clears the isolated runtime context and falls back to the persisted GameDefinition values.
func reset_runtime_context() -> void:
	_runtime_context_active = false
	_runtime_context = {}
	_runtime_internal_context = {}


## Writes a nested value into the internal context.
func set_internal_context_value(path: Array[String], value: Variant) -> void:
	if not ANgin.GameDefinition or path.is_empty():
		return

	var internal_context: Dictionary = get_internal_context().duplicate(true)
	var ctx: Dictionary = internal_context

	for index: int in range(path.size() - 1):
		var key: String = path[index]
		var next_value: Variant = ctx.get(key)
		if not next_value is Dictionary:
			ctx[key] = {}
		ctx = ctx[key]

	ctx[path[path.size() - 1]] = value
	if _should_use_runtime_context():
		_runtime_internal_context = internal_context
		return
	ANgin.GameDefinition.internal_context = internal_context


## Reads a nested value from the internal context (or null when not found).
func get_internal_context_value(path: Array[String]) -> Variant:
	if path.is_empty():
		return null
	return ANginUtilities.get_value_at_path(get_internal_context(), path)


func set_runtime_state(key: String, value: Variant) -> void:
	set_internal_context_value([INTERNAL_CONTEXT_RUNTIME, key], value)


func get_runtime_state(key: String, fallback: Variant = null) -> Variant:
	var value: Variant = get_internal_context_value([INTERNAL_CONTEXT_RUNTIME, key])
	if value == null:
		return fallback
	return value


func _should_use_runtime_context() -> bool:
	return _runtime_context_active or not Engine.is_editor_hint()


func _ensure_runtime_context() -> void:
	if _runtime_context_active:
		return
	initialize_runtime_context()


func _duplicate_context_dictionary(source: Variant) -> Dictionary[String, Variant]:
	if not source is Dictionary:
		return {}
	return source.duplicate(true)


## Loads a chapter and emits the loaded signal
func load_chapter(chapter: Resource) -> void:  # ANginChapterDefinition
	if not chapter:
		ANginLog.warn(["ANginChapterManager: Cannot load null chapter"])
		return

	current = chapter
	if ANgin.GameDefinition:
		current_index = ANgin.GameDefinition.chapters.find(chapter)
	else:
		current_index = -1

	ANginLog.info(["ANginChapterManager: Chapter '%s' loaded!" % chapter.resource_name])
	ANgin.SignalBus.editor_chapter_loaded.emit()


## Loads a chapter by its index in the chapter list
func load_chapter_by_index(index: int) -> void:
	if not ANgin.GameDefinition:
		ANginLog.warn(["ANginChapterManager: No GameDefinition available"])
		return
	if index < 0 or index >= ANgin.GameDefinition.chapters.size():
		ANginLog.warn(["ANginChapterManager: Chapter index %d out of bounds" % index])
		return
	load_chapter(ANgin.GameDefinition.chapters[index])


## Loads a chapter by its resource_name
func load_chapter_by_name(name: String) -> void:
	if not ANgin.GameDefinition:
		return
	var chapter: Resource = ANgin.GameDefinition.get_chapter_by_name(name)
	if chapter:
		load_chapter(chapter)


## Unloads the current chapter
func unload() -> void:
	var name: String = get_chapter_name()
	current = null
	current_index = -1
	ANginLog.info(["ANginChapterManager: Chapter '%s' unloaded!" % name])
	ANgin.SignalBus.editor_chapter_unloaded.emit()


## Loads the next chapter if available
func next_chapter() -> bool:
	if not ANgin.GameDefinition:
		return false
	if current_index + 1 < ANgin.GameDefinition.chapters.size():
		load_chapter_by_index(current_index + 1)
		return true
	return false


## Loads the previous chapter if available
func previous_chapter() -> bool:
	if current_index - 1 >= 0:
		load_chapter_by_index(current_index - 1)
		return true
	return false


## Normalizes a chapter file path so that the chapter `.tres` lives inside its
## own folder when `GameDefinition.chapter_create_folder` is enabled.
##   `/some/dir/foo.tres`  →  `/some/dir/foo/foo.tres`
## When the setting is off, the path is returned unchanged.
static func wrap_path_in_chapter_folder(path: String) -> String:
	if not ANgin.GameDefinition or not ANgin.GameDefinition.chapter_create_folder:
		return path
	var basename: String = path.get_file().get_basename()
	var extension: String = path.get_extension()
	if basename.is_empty() or extension.is_empty():
		return path
	var directory: String = path.get_base_dir()
	return directory.path_join(basename).path_join("%s.%s" % [basename, extension])


## Creates the parent folder for a chapter file if it does not yet exist.
## Skips no-op cases like an empty base dir or bare `res://`.
static func _ensure_chapter_folder(target_path: String) -> void:
	var directory: String = target_path.get_base_dir()
	if directory.is_empty() or directory == "res://":
		return
	var absolute: String = ProjectSettings.globalize_path(directory)
	if absolute.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(absolute)


## Creates a new chapter at `path`, normalizing the layout for the active
## GameDefinition, ensuring the containing folder exists, saving the chapter
## and registering it with the GameDefinition. Returns the saved chapter
## (typed as Resource to avoid a circular ANginChapterDefinition import).
func create_chapter(path: String) -> Resource:  # Returns ANginChapterDefinition
	var sanitized_path: String = ANginUtilities.get_sanitized_path(path)
	var target_path: String = wrap_path_in_chapter_folder(sanitized_path)
	_ensure_chapter_folder(target_path)
	var chapter_script: GDScript = load(
		"res://addons/angin/definitions/chapter/angin_chapter_definition.gd"
	)
	var chapter: Resource = chapter_script.new()
	chapter.resource_name = ANginUtilities.get_file_name(target_path)
	chapter.resource_path = target_path
	if ResourceSaver.save(chapter) != OK:
		printerr("ANginChapterManager: Failed to save chapter: ", chapter.resource_name)
		return null
	ANginLog.info(["ANginChapterManager: Created new chapter '%s'" % chapter.resource_name])
	if ANgin.GameDefinition:
		ANgin.GameDefinition.add_chapter(chapter)
	return chapter
