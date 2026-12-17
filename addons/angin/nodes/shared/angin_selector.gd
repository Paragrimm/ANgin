@tool
class_name ANginSelector
extends HBoxContainer

signal file_selected
signal removed

@export var text: String:
	set(value):
		text = value
		select.text = "Select %s ..." % text
@export var allowed_file_extensions: Array[String] = []
@export var select: Button
@export var remove: Button

var _current_path: String


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Init
	remove.icon = ANginUtilities.get_editor_icon("Remove")
	remove.visible = false
	select.icon = ANginUtilities.get_editor_icon("PackedScene")

	# Signals
	select.pressed.connect(_on_select)
	remove.pressed.connect(_on_remove)


func init(resource: Resource) -> void:
	if not resource:
		return
	_current_path = resource.resource_path
	var display_source: String = (
		resource.resource_name if not resource.resource_name.is_empty() else resource.resource_path
	)
	select.text = ANginUtilities.get_file_name(display_source)
	remove.visible = true


func reset() -> void:
	_current_path = ""
	select.text = "Select %s ..." % text
	remove.visible = false


func _on_select() -> void:
	(
		ANginUtilities
		. open_file_dialog(
			"Select %s" % text,
			FileDialog.FILE_MODE_OPEN_FILE,
			"file_selected",
			_on_file_selected,
			allowed_file_extensions,
		)
	)


func _on_remove() -> void:
	if _current_path.is_empty():
		return
	reset()
	removed.emit()


func _on_file_selected(path: String) -> void:
	var resource: Resource = load(path)
	resource.resource_name = ANginUtilities.get_file_name(path)
	resource.resource_path = path
	init(resource)
	file_selected.emit(resource)
