@tool
class_name ANginChapterRow
extends PanelContainer
## ANgin Chapter Row
##
## UI element representing a single chapter in the project overview.

@export var button_open_graph: Button
@export var checkbox_start: ANginStartCheckbox
@export var button_delete: Button

var chapter_definition: ANginChapterDefinition


func _ready() -> void:
	# Icons
	button_open_graph.icon = ANginUtilities.get_editor_icon("GraphEdit")
	button_delete.icon = ANginUtilities.get_editor_icon("Remove")

	# Signals
	button_open_graph.pressed.connect(_on_open_graph)
	button_delete.pressed.connect(_on_delete)
	checkbox_start.toggled.connect(_on_start_toggled)
	ANgin.SignalBus.connect_if("editor_start_chapter_changed", _update_start_checkbox)


func _exit_tree() -> void:
	ANgin.SignalBus.disconnect_if("editor_start_chapter_changed", _update_start_checkbox)


func init(chapter: ANginChapterDefinition) -> void:
	chapter_definition = chapter
	button_open_graph.text = chapter_definition.resource_name
	_update_start_checkbox()


func _update_start_checkbox() -> void:
	if not ANgin.GameDefinition or not chapter_definition:
		return
	var chapter_index: int = ANgin.GameDefinition.chapters.find(chapter_definition)
	var is_start: bool = chapter_index == ANgin.GameDefinition.start_chapter_index
	# Avoid triggering the signal when setting programmatically
	checkbox_start.set_pressed_no_signal(is_start)


func _on_start_toggled(toggled_on: bool) -> void:
	if not ANgin.GameDefinition or not chapter_definition:
		return
	if toggled_on:
		var chapter_index: int = ANgin.GameDefinition.chapters.find(chapter_definition)
		if chapter_index >= 0:
			ANgin.GameDefinition.start_chapter_index = chapter_index


func _on_open_graph() -> void:
	ANgin.ChapterManager.load_chapter(chapter_definition)


func _on_delete() -> void:
	if not ANgin.GameDefinition:
		return
	ANgin.GameDefinition.remove_chapter(chapter_definition)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(chapter_definition.resource_path))
	EditorInterface.get_resource_filesystem().scan()
	queue_free()
