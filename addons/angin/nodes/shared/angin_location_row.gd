@tool
class_name ANginLocationRow
extends Control
## ANgin Location Row
##
## UI element inside a GraphNode representing a location direction.
## Shows the location image; BGM/Script/AutoAdvance.

@export var texture_button: TextureButton

var definition: ANginLocationDefinition


func _ready() -> void:
	if not definition:
		return
	init()

	if texture_button:
		texture_button.pressed.connect(_on_pressed)


func init() -> void:
	if not texture_button or not definition:
		return
	ANginControlFactory.InitGraphNodeLocationTextureButton(texture_button)
	if definition.image:
		texture_button.texture_normal = definition.image


func _on_pressed() -> void:
	ANginUtilities.open_file_dialog(
		"Select Image",
		FileDialog.FILE_MODE_OPEN_FILE,
		"file_selected",
		_on_file_selected,
		["*.png", "*.jpg", "*.jpeg", "*.tres", "*.res"]
	)


func _on_file_selected(path: String) -> void:
	var resource: Resource = load(path)
	if not resource is Texture:
		return
	texture_button.texture_normal = resource
	definition.image = resource
	_save_location_definition()
	ANgin.SignalBus.editor_location_texture.emit(definition)


func _save_location_definition() -> void:
	ANginUtilities.save(definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)
