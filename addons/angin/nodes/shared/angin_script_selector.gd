@tool
class_name ANginScriptSelector
extends Control
## ANgin Script Selector
##
## Reusable component for selecting and removing a GDScript.
## Emits file_selected and removed signals; use init() / reset() to set state.

signal file_selected(script: GDScript)
signal removed

const SELECT_TEXT: String = "Select Script ..."

@export var label: Label
@export var _select: Button
@export var _remove: Button


func _ready() -> void:
	_select.text = SELECT_TEXT
	_remove.visible = false
	_remove.icon = ANginUtilities.get_editor_icon("Remove")
	_select.pressed.connect(_on_select_pressed)
	_remove.pressed.connect(_on_remove_pressed)


func init(script: GDScript) -> void:
	if not script:
		reset()
		return
	_remove.visible = true
	_select.text = ANginUtilities.get_file_name(script.resource_path)
	_select.icon = ANginUtilities.get_editor_icon("Script")


func reset() -> void:
	_select.text = SELECT_TEXT
	_select.icon = null
	_remove.visible = false


func _on_select_pressed() -> void:
	ANginUtilities.open_file_dialog(
		"Select Script",
		FileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		func(path: String): _on_file_selected(path),
		["*.gd"]
	)


func _on_file_selected(path: String) -> void:
	var resource: Resource = load(path)
	if not resource is GDScript:
		return
	init(resource as GDScript)
	file_selected.emit(resource as GDScript)


func _on_remove_pressed() -> void:
	reset()
	removed.emit()
