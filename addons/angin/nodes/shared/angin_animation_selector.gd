@tool
class_name ANginAnimationSelector
extends Control
## ANgin Animation Selector
##
## UI Component that provides option buttons that allows the user to select an animation

signal action_changed

const OPTION_BUTTON_LIBRARIES_NAME: String = "Libraries"
const OPTION_BUTTON_ANIMATIONS_NAME: String = "Animations"
const OPTION_BUTTON_NO_LIBRARY: String = "No Library"
const OPTION_BUTTON_NO_ANIMATION: String = "No Animation"

@export var label: Label
@export var _option_button_libraries: OptionButton
@export var _option_button_animations: OptionButton

var action_definition: ANginActionDefinition


func _ready() -> void:
	_init_libraries()
	_init_animations()


# Public


func load() -> void:
	var index: int = 0
	if action_definition:
		index = ANginUtilities.find_option_index(
			_option_button_libraries, action_definition.library_name
		)
		if index <= -1:
			index = 0
	_option_button_libraries.select(index)
	_on_library_selected(index)


func reset() -> void:
	action_definition = null
	_option_button_libraries.select(0)
	_option_button_animations.select(0)


func set_disabled(is_disabled: bool = true) -> void:
	_option_button_animations.disabled = is_disabled
	_option_button_libraries.disabled = is_disabled


func is_configured() -> bool:
	return action_definition and action_definition.is_defined()


# Private


func _init_libraries() -> void:
	_option_button_libraries.name = OPTION_BUTTON_LIBRARIES_NAME
	_option_button_libraries.clear()
	_option_button_libraries.add_item(OPTION_BUTTON_NO_LIBRARY)

	for key: StringName in ANginAction.animation_library_map:
		_option_button_libraries.add_item(key)
	_option_button_libraries.select(0)

	if not _option_button_libraries.item_selected.is_connected(_on_library_selected):
		_option_button_libraries.item_selected.connect(_on_library_selected)


func _init_animations() -> void:
	_option_button_animations.name = OPTION_BUTTON_ANIMATIONS_NAME
	if (
		not _option_button_libraries
		or ANginAction.animation_library_map.is_empty()
		or _option_button_libraries.selected <= 0
	):
		_option_button_animations.visible = false
		_option_button_animations.clear()
		return
	_option_button_animations.visible = true
	var key: StringName = ANginAction.animation_library_map.keys()[
		_option_button_libraries.selected - 1
	]
	_option_button_animations.clear()
	_option_button_animations.add_item(OPTION_BUTTON_NO_ANIMATION)
	for animation: StringName in ANginAction.animation_library_map[key].get_animation_list():
		_option_button_animations.add_item(animation)
	_option_button_animations.select(0)
	if not _option_button_animations.item_selected.is_connected(_on_animation_selected):
		_option_button_animations.item_selected.connect(_on_animation_selected)


# Listeners


func _on_library_selected(index: int) -> void:
	var text: String = _option_button_libraries.get_item_text(index)

	if text == OPTION_BUTTON_NO_LIBRARY:
		action_definition = null
		_init_animations()
		action_changed.emit()
		return
	elif not action_definition:
		action_definition = ANginActionDefinition.new()

	var library_changed: bool = action_definition.library_name != text
	action_definition.library_name = text

	_init_animations()

	if library_changed:
		_option_button_animations.select(0)
		action_definition.animation_name = ""
	else:
		if not action_definition.animation_name.is_empty():
			var anim_index: int = ANginUtilities.find_option_index(
				_option_button_animations, action_definition.animation_name
			)
			if anim_index > 0:
				_option_button_animations.select(anim_index)
			else:
				_option_button_animations.select(0)
				action_definition.animation_name = ""
		else:
			_option_button_animations.select(0)

	action_changed.emit()


func _on_animation_selected(index: int) -> void:
	if not action_definition:
		return
	var text: String = _option_button_animations.get_item_text(index)
	if text == OPTION_BUTTON_NO_ANIMATION:
		action_definition.animation_name = ""
	else:
		action_definition.animation_name = text
	action_changed.emit()
