@tool
class_name ANginProjectOverview
extends ANginMainScreenContent
## ANgin Project Overview
##
## Shows the list of chapters for the currently loaded game definition.

const IDENTIFIER: String = "ANginProjectOverview"
static var ICON: Texture2D:
	get():
		return ANginUtilities.get_editor_icon("Control")
	set(value):
		return

static var instance: ANginProjectOverview = null

@export var chapters_container: VBoxContainer
@export var button_new_chapter: Button
@export var label_no_game_definition: Label


func _ready() -> void:
	# Signals
	button_new_chapter.pressed.connect(_on_new_chapter)
	ANgin.SignalBus.connect_if(
		"editor_game_definition_initialized", _on_game_definition_initialized
	)
	ANgin.SignalBus.connect_if("editor_chapters_changed", _load_chapters)

	# Initial load
	_update_visibility()
	_load_chapters()


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func activate() -> void:
	ANgin.DockManager.hide_all_docks()
	_update_visibility()
	_load_chapters()


func deactivate() -> void:
	# Hide all docks when leaving project overview
	ANgin.DockManager.hide_all_docks()


func get_breadcrumb_segments() -> Array[Dictionary]:
	return [{"label": "ANgin", "callable": Callable()}]


func _update_visibility() -> void:
	var has_game_def: bool = ANgin.GameDefinition != null
	if chapters_container:
		chapters_container.visible = has_game_def
	if button_new_chapter:
		button_new_chapter.visible = has_game_def
	if label_no_game_definition:
		label_no_game_definition.visible = not has_game_def


## Synchronously loads all chapters from the GameDefinition
func _load_chapters() -> void:
	clear()
	if not ANgin.GameDefinition:
		return
	for chapter: Resource in ANgin.GameDefinition.chapters:
		add_chapter(chapter)


func add_chapter(chapter: Resource) -> void:  # ANginChapterDefinition
	var chapter_row: ANginChapterRow = ANginUtilities.scene(ANginChapterRow)
	chapter_row.init(chapter)
	if ANgin.GameDefinition.chapters.size() == 1:
		chapter_row.checkbox_start.set_pressed_no_signal(true)
		chapter_row.checkbox_start.disabled = true
	chapters_container.add_child(chapter_row)


func clear() -> void:
	if chapters_container:
		ANginUtilities.free_children_of(chapters_container)


func _on_game_definition_initialized() -> void:
	_update_visibility()
	_load_chapters()


func _on_new_chapter() -> void:
	ANginUtilities.open_file_dialog(
		"New Chapter",
		EditorFileDialog.FILE_MODE_SAVE_FILE,
		"file_selected",
		_on_chapter_file_selected,
		["*.tres"]
	)


func _on_chapter_file_selected(path: String) -> void:
	# Layout normalization (folder-wrap, mkdir) is handled inside create_chapter.
	var chapter: Resource = ANgin.ChapterManager.create_chapter(path)
	if chapter and Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
