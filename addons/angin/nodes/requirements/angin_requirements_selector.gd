@tool
class_name ANginRequirementsSelector
extends VBoxContainer
## ANgin Requirements Selector
##
## UI Component for the requirements

@export var button_add: Button
@export var button_refresh: Button
@export var label_no_data: Label
@export var container: Control

signal changed

var requirement_definitions: Array[ANginRequirementDefinition] = []:
	set(value):
		requirement_definitions = value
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


func set_requirements(requirement_definitions: Array[ANginRequirementDefinition]) -> void:
	self.requirement_definitions = requirement_definitions
	_load()


func add_requirement(requirement_definition: ANginRequirementDefinition) -> void:
	self.requirement_definitions.append(requirement_definition)
	_add_requirement_control(requirement_definition)


func delete_requirement(requirement_definition: ANginRequirementDefinition) -> void:
	self.requirement_definitions.erase(requirement_definition)


# Private


func _set_visibility(visible: bool) -> void:
	label_no_data.visible = not visible
	container.visible = visible


func _load() -> void:
	_clear_requirement_controls()
	if _check_data():
		for requirement_definition: ANginRequirementDefinition in self.requirement_definitions:
			_add_requirement_control(requirement_definition)


func _add_requirement_control(requirement_definition: ANginRequirementDefinition) -> void:
	var requirement_control: ANginRequirement = ANginUtilities.scene(ANginRequirement)
	container.add_child(requirement_control)
	requirement_control.definition = requirement_definition
	requirement_control.remove.connect(_on_remove)


func _clear_requirement_controls() -> void:
	ANginUtilities.free_children_of(container)


func _check_data() -> bool:
	var context: Dictionary[String, Variant] = (
		ANgin.ChapterManager.get_context() if ANgin.ChapterManager else {}
	)
	if context and not context.is_empty():
		_set_visibility(true)
		button_add.disabled = false
		return true
	else:
		_set_visibility(false)
		button_add.disabled = true
		return false


# Listeners


func _on_remove(
	requirement_control: Control, requirement_definition: ANginRequirementDefinition
) -> void:
	if get_node_or_null(str(requirement_control.name)):
		remove_child(requirement_control)
	delete_requirement(requirement_definition)
	changed.emit()


func _on_add() -> void:
	var requirement_definition: ANginRequirementDefinition = ANginRequirementDefinition.new()
	add_requirement(requirement_definition)
	changed.emit()


func _on_refresh() -> void:
	_load()
