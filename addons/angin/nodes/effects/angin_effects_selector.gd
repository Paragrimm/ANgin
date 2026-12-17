@tool
class_name ANginEffectsSelector
extends VBoxContainer
## ANgin Effects Selector
##
## UI Component for the effects

@export var label: Label
@export var button_add: Button
@export var button_refresh: Button
@export var label_no_data: Label
@export var container: Control

signal changed

var effect_definitions: Array[ANginEffectDefinition] = []:
	set(value):
		effect_definitions = value
		_load()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Init
	button_add.icon = ANginUtilities.get_editor_icon("Add")
	button_refresh.icon = ANginUtilities.get_editor_icon("Reload")
	_check_data()

	# Signals
	button_add.pressed.connect(_on_add)
	button_refresh.pressed.connect(_on_refresh)
	ANgin.SignalBus.connect_if("editor_game_definition_context_changed", _on_refresh)
	ANgin.SignalBus.connect_if("editor_game_definition_initialized", _on_refresh)
	ANgin.SignalBus.connect_if("editor_chapter_loaded", _on_refresh)
	ANgin.SignalBus.connect_if("editor_chapter_unloaded", _on_refresh)


# Public


func set_effects(effect_definitions: Array[ANginEffectDefinition]) -> void:
	self.effect_definitions = effect_definitions
	_load()


func add_effect(effect_definition: ANginEffectDefinition) -> void:
	self.effect_definitions.append(effect_definition)
	_add_effect_control(effect_definition)


func delete_effect(effect_definition: ANginEffectDefinition) -> void:
	self.effect_definitions.erase(effect_definition)


# Private


func _set_visibility(visible: bool) -> void:
	label_no_data.visible = not visible
	container.visible = visible


func _load() -> void:
	_clear_effect_controls()
	if _check_data():
		for effect_definition: ANginEffectDefinition in self.effect_definitions:
			_add_effect_control(effect_definition)


func _add_effect_control(effect_definition: ANginEffectDefinition) -> void:
	var effect_control: ANginEffect = ANginUtilities.scene(ANginEffect)
	container.add_child(effect_control)
	effect_control.definition = effect_definition
	effect_control.remove.connect(_on_remove)


func _clear_effect_controls() -> void:
	ANginUtilities.free_children_of(container)


func _check_data() -> bool:
	var context: Dictionary[String, Variant] = (
		ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	)
	if context and not context.is_empty():
		_set_visibility(true)
		return true
	else:
		_set_visibility(false)
		return false


# Listeners


func _on_remove(effect_control: Control, effect_definition: ANginEffectDefinition) -> void:
	if get_node_or_null(str(effect_control.name)):
		remove_child(effect_control)
	delete_effect(effect_definition)
	changed.emit()


func _on_add() -> void:
	var effect_definition: ANginEffectDefinition = ANginEffectDefinition.new()
	add_effect(effect_definition)
	changed.emit()


func _on_refresh() -> void:
	_load()
