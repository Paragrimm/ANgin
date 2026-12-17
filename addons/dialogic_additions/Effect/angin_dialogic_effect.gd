@tool
extends DialogicVisualEditorField

@export var effect: ANginEffect
@export var label_info: Label
@export var button_reload: Button

var _effect_definition: ANginEffectDefinition = ANginEffectDefinition.new()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	ANginLog.info(["_ready"])
	ANgin.SignalBus.connect_if("editor_chapter_loaded", _update_visibility)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _update_visibility)
	ANgin.SignalBus.connect_if("editor_game_definition_context_changed", _update_visibility)
	ANgin.SignalBus.connect_if("editor_game_definition_initialized", _update_visibility)
	_update_visibility()
	_init_reload()


func _update_visibility() -> void:
	ANginLog.info(["_update_visibility"])
	effect.visible = false
	label_info.visible = true

	var has_game_definition: bool = ANgin.GameDefinition != null
	if not has_game_definition:
		label_info.text = "No Game Definition loaded!"
		return

	var has_context: bool = not ANgin.GameDefinition.context.is_empty()
	if not has_context:
		label_info.text = "No Context defined!"
		return

	label_info.visible = false
	effect.visible = true
	effect.deletable = false
	if not effect.changed.is_connected(_on_changed):
		effect.changed.connect(_on_changed)


func _init_reload() -> void:
	button_reload.icon = ANginUtilities.get_editor_icon("Reload")
	button_reload.text = ""
	button_reload.pressed.connect(_on_reload)


func _load_display_info(info: Dictionary) -> void:
	ANginLog.info(["Info:", info])

	# Update visibility first
	_update_visibility()

	if not ANgin.GameDefinition:
		return

	if not info.has("data") or info.data.is_empty():
		return

	_effect_definition.property_path = _parse_property_path(info.data.property_path)
	_effect_definition.operator = info.data.operator
	_effect_definition.value_type = info.data.value_type
	_effect_definition.value = info.data.value

	effect.set_effect_definition(_effect_definition)


func _set_value(value: Variant) -> void:
	ANginLog.info(["SetValue:", value])


func _parse_property_path(string: String) -> Array[String]:
	var path_array: Array[String] = []
	for part in str(string).split(","):
		if part != "":
			path_array.append(part)
	return path_array


func _on_changed() -> void:
	ANginLog.info(["on_changed"])
	ANginLog.info([_effect_definition.property_path], 1)
	ANginLog.info([_effect_definition.operator], 1)
	ANginLog.info([_effect_definition.value_type], 1)
	ANginLog.info([_effect_definition.value], 1)
	value_changed.emit("property_path", ",".join(_effect_definition.property_path))
	value_changed.emit("operator", _effect_definition.operator)
	value_changed.emit("value_type", _effect_definition.value_type)
	value_changed.emit("value", _effect_definition.value)
	ANginUtilities.save(_effect_definition)


func _on_reload() -> void:
	_update_visibility()
