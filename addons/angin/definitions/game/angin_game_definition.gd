@tool
class_name ANginGameDefinition
extends ANginDefinition
## ANgin Game Definition
##
## The central game definition (singleton). Contains global settings,
## context, cursors, and a list of chapters.

const IDENTIFIER: String = "ANginGameDefinition"
static var _editor_save_suppression_depth: int = 0

## Global context available to all chapters
@export var context: Dictionary[String, Variant] = {}:
	set(value):
		context = value
		_emit_editor_signal(&"editor_game_definition_context_changed")
		_save_if_editor()

## Internal context for runtime/debug state.
## Not intended for effects/requirements UI.
@export var internal_context: Dictionary[String, Variant] = {}:
	set(value):
		internal_context = value
		_emit_editor_signal(&"editor_game_definition_internal_context_changed")
		_save_if_editor()

@export_group("General")
## Root folder for all game assets. File dialogs open here by default.
## Leave empty to use the full project (res://).
@export_dir var root_folder: String = "":
	set(value):
		root_folder = value
		_save_if_editor()
## When enabled, creating a new chapter also creates a matching subfolder inside root_folder.
@export var chapter_create_folder: bool = false:
	set(value):
		chapter_create_folder = value
		_save_if_editor()

@export_group("Chapters")
## Index of the chapter that will be loaded on startup (for testing purposes)
@export var start_chapter_index: int = 0:
	set(value):
		if value == start_chapter_index:
			return
		start_chapter_index = value
		if Engine.is_editor_hint():
			_emit_editor_signal(&"editor_start_chapter_changed")
			_save_if_editor()

## Ordered list of all chapters in this game
## Note: Using untyped Array to avoid circular dependency with ANginChapterDefinition
@export var chapters: Array = []:
	set(value):
		chapters = value
		_emit_editor_signal(&"editor_chapters_changed")
		_save_if_editor()

@export_group("Cursor")
## Always shown, even when not hovering a hotspot
@export var cursor_default: Texture:
	set(value):
		cursor_default = value
		_save_if_editor()
## Used for hotspots that navigate left
@export var cursor_left: Texture:
	set(value):
		cursor_left = value
		_save_if_editor()
## Used for hotspots that navigate right
@export var cursor_right: Texture:
	set(value):
		cursor_right = value
		_save_if_editor()
## Used for hotspots that navigate forward
@export var cursor_forward: Texture:
	set(value):
		cursor_forward = value
		_save_if_editor()
## Used for interaction/pickup hotspots
@export var cursor_interact: Texture:
	set(value):
		cursor_interact = value
		_save_if_editor()
## Additional cursors for custom use cases
@export var cursor_additional: Array[Texture]:
	set(value):
		cursor_additional = value
		_save_if_editor()

@export_group("Audio")
## Audio bus used for background music playback
@export var audio_bgm_bus: StringName = &"Master":
	set(value):
		audio_bgm_bus = value
		_save_if_editor()
## Audio bus used for sound effects playback
@export var audio_sfx_bus: StringName = &"Master":
	set(value):
		audio_sfx_bus = value
		_save_if_editor()
## Default background music stream for all locations (can be overridden per location)
@export var audio_default_bgm: AudioStream:
	set(value):
		audio_default_bgm = value
		_save_if_editor()
## Default sound played when hovering over a hotspot
@export var audio_default_hotspot_enter_sfx: AudioStream:
	set(value):
		audio_default_hotspot_enter_sfx = value
		_save_if_editor()
## Default sound played when leaving a hotspot
@export var audio_default_hotspot_exit_sfx: AudioStream:
	set(value):
		audio_default_hotspot_exit_sfx = value
		_save_if_editor()
## Default sound played when interacting with a hotspot
@export var audio_default_hotspot_interact_sfx: AudioStream:
	set(value):
		audio_default_hotspot_interact_sfx = value
		_save_if_editor()
## Sound played when clicking on empty background
@export var audio_empty_click_sfx: AudioStream:
	set(value):
		audio_empty_click_sfx = value
		_save_if_editor()
## Maximum number of simultaneously playing sound effects
@export var audio_max_concurrent_sfx: int = 8:
	set(value):
		audio_max_concurrent_sfx = value
		_save_if_editor()
## Duration in seconds for BGM crossfade transitions
@export var audio_bgm_crossfade_duration: float = 0.5:
	set(value):
		audio_bgm_crossfade_duration = value
		_save_if_editor()

## Deprecated compatibility field. Runtime scene overrides are no longer used.
@export_storage var audio_choice_view_scene: PackedScene:
	set(value):
		audio_choice_view_scene = value
		_save_if_editor()
## Deprecated compatibility field. Runtime scene overrides are no longer used.
@export_storage var text_passage_view_scene: PackedScene:
	set(value):
		text_passage_view_scene = value
		_save_if_editor()

@export_group("Stage")
## Node name used for the current background/location in the runtime stage
@export var stage_background_current_name: StringName = &"Background_Current":
	set(value):
		stage_background_current_name = value
		_save_if_editor()
## Node name used for the previous background/location during transitions
@export var stage_background_previous_name: StringName = &"Background_Previous":
	set(value):
		stage_background_previous_name = value
		_save_if_editor()
## Animation library used for the default location transition
@export var stage_default_transition_library: StringName = &"Transition":
	set(value):
		stage_default_transition_library = value
		_save_if_editor()
## Animation name used for the default location transition
@export var stage_default_transition_animation: StringName = &"Shader_Clock":
	set(value):
		stage_default_transition_animation = value
		_save_if_editor()

@export_group("Topic Links")
## Color for active, not-yet-visited topic links in passage text.
## Falls back to ANginTheme.COLOR_INFO when not set via the inspector.
@export var topic_link_color_active: Color = Color(0.247, 0.318, 0.710):
	set(value):
		topic_link_color_active = value
		_save_if_editor()
## Color for active topic links the player has already clicked.
## Falls back to ANginTheme.COLOR_TOPIC_VISITED when not set.
@export var topic_link_color_visited: Color = Color(0.502, 0.392, 0.706):
	set(value):
		topic_link_color_visited = value
		_save_if_editor()
## Color for topic links that are currently disabled (requirements not met or target missing).
## Falls back to ANginTheme.COLOR_DISABLED when not set.
@export var topic_link_color_disabled: Color = Color.DARK_GRAY:
	set(value):
		topic_link_color_disabled = value
		_save_if_editor()

@export_group("Hotspot Automation")
## Enable automatic hotspot creation and management
@export var hotspot_auto_enabled: bool = true:
	set(value):
		hotspot_auto_enabled = value
		_save_if_editor()
## Automatically create turn left/right hotspots for first-person nodes
@export var hotspot_auto_create_turn_hotspots: bool = true:
	set(value):
		hotspot_auto_create_turn_hotspots = value
		_save_if_editor()
## Automatically create forward/backward hotspots on graph connections
@export var hotspot_auto_create_forward_backward_hotspots: bool = true:
	set(value):
		hotspot_auto_create_forward_backward_hotspots = value
		_save_if_editor()
## Automatically generate polygon shapes for auto hotspots
@export var hotspot_auto_polygon_enabled: bool = true:
	set(value):
		hotspot_auto_polygon_enabled = value
		_save_if_editor()
## Automatically assign transition animations to navigation hotspots
@export var hotspot_auto_assign_transition_animations: bool = true:
	set(value):
		hotspot_auto_assign_transition_animations = value
		_save_if_editor()
## Width ratio for left/right turn hotspot polygons (0.05–0.45)
@export_range(0.05, 0.45, 0.01) var hotspot_auto_side_width_ratio: float = 0.20:
	set(value):
		hotspot_auto_side_width_ratio = value
		_save_if_editor()
## Width ratio for forward hotspot polygon (0.05–0.95)
@export_range(0.05, 0.95, 0.01) var hotspot_auto_forward_width_ratio: float = 0.30:
	set(value):
		hotspot_auto_forward_width_ratio = value
		_save_if_editor()
## Height ratio for forward hotspot polygon (0.05–0.95)
@export_range(0.05, 0.95, 0.01) var hotspot_auto_forward_height_ratio: float = 0.35:
	set(value):
		hotspot_auto_forward_height_ratio = value
		_save_if_editor()

# Chapter CRUD Operations


## Returns the validated start chapter index (clamped to valid range)
func get_valid_start_chapter_index() -> int:
	if chapters.is_empty():
		return 0
	return clampi(start_chapter_index, 0, chapters.size() - 1)


func add_chapter(chapter: Resource) -> void:  # ANginChapterDefinition
	if chapters.has(chapter):
		return
	chapter.order = chapters.size()
	chapters.append(chapter)
	_save_if_editor()
	_emit_editor_signal(&"editor_chapters_changed")


func remove_chapter(chapter: Resource) -> void:  # ANginChapterDefinition
	if not chapters.has(chapter):
		return
	chapters.erase(chapter)
	_reorder_chapters()
	_save_if_editor()
	_emit_editor_signal(&"editor_chapters_changed")


func get_chapter(index: int) -> Resource:  # Returns ANginChapterDefinition
	if index < 0 or index >= chapters.size():
		return null
	return chapters[index]


func get_chapter_by_name(name: String) -> Resource:  # Returns ANginChapterDefinition
	for chapter in chapters:
		if chapter.resource_name == name:
			return chapter
	return null


func move_chapter(from_index: int, to_index: int) -> void:
	if from_index < 0 or from_index >= chapters.size():
		return
	if to_index < 0 or to_index >= chapters.size():
		return
	var chapter: Resource = chapters[from_index]  # ANginChapterDefinition
	chapters.remove_at(from_index)
	chapters.insert(to_index, chapter)
	_reorder_chapters()
	_save_if_editor()
	_emit_editor_signal(&"editor_chapters_changed")


func _reorder_chapters() -> void:
	for i in range(chapters.size()):
		chapters[i].order = i


# Cursor Methods


## Returns all named cursors as a label → texture mapping (null values excluded)
func get_named_cursors() -> Dictionary:
	var result: Dictionary = {}
	if cursor_default:
		result["Default"] = cursor_default
	if cursor_left:
		result["Left"] = cursor_left
	if cursor_right:
		result["Right"] = cursor_right
	if cursor_forward:
		result["Forward"] = cursor_forward
	if cursor_interact:
		result["Interact"] = cursor_interact
	return result


## Returns all cursors in a flat array (named + additional), null values filtered out
func get_all_cursors() -> Array[Texture]:
	var result: Array[Texture] = []
	for tex: Texture in [
		cursor_default, cursor_left, cursor_right, cursor_forward, cursor_interact
	]:
		if tex:
			result.append(tex)
	for tex: Texture in cursor_additional:
		if tex:
			result.append(tex)
	return result


func has_additional_cursor(cursor: Texture) -> bool:
	if not cursor or not cursor.resource_name:
		return false
	for existing: Texture in cursor_additional:
		if existing and existing.resource_name == cursor.resource_name:
			return true
	return false


func add_additional_cursor(cursor: Texture, name: String) -> void:
	if has_additional_cursor(cursor):
		return
	cursor.resource_name = name
	cursor_additional.append(cursor)
	_save_if_editor()


func remove_additional_cursor(cursor: Texture) -> void:
	cursor_additional.erase(cursor)
	_save_if_editor()


func _save_if_editor() -> void:
	if Engine.is_editor_hint() and not is_editor_save_suppressed():
		ANginUtilities.save(self)


func _emit_editor_signal(signal_name: StringName) -> void:
	if not Engine.is_editor_hint():
		return
	if ANgin.SignalBus and ANgin.SignalBus.has_signal(signal_name):
		ANgin.SignalBus.emit_signal(signal_name)


static func push_editor_save_suppression() -> void:
	_editor_save_suppression_depth += 1


static func pop_editor_save_suppression() -> void:
	_editor_save_suppression_depth = maxi(0, _editor_save_suppression_depth - 1)


static func is_editor_save_suppressed() -> bool:
	return _editor_save_suppression_depth > 0
