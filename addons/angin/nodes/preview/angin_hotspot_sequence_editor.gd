@tool
class_name ANginHotspotSequenceEditor
extends VBoxContainer
## ANgin Hotspot Sequence Editor
##
## Embedded editor for ANginHotspotSequenceDefinition on hotspot level.

@export var button_add_step: Button
@export var collapsible_steps: FoldableContainer
@export var steps_container: VBoxContainer
@export var label_empty_steps: Label

var hotspot_definition: ANginHotspotDefinition:
	set(value):
		hotspot_definition = value
		if _is_ready:
			_load()

var _is_ready: bool = false
var _is_loading: bool = false


func _ready() -> void:
	_is_ready = true
	_connect_signals()
	_init_buttons()
	_load()


func _connect_signals() -> void:
	if button_add_step and not button_add_step.pressed.is_connected(_on_add_step_pressed):
		button_add_step.pressed.connect(_on_add_step_pressed)


func _init_buttons() -> void:
	if button_add_step:
		button_add_step.icon = ANginUtilities.get_editor_icon("Add")


func _get_sequence_definition() -> ANginHotspotSequenceDefinition:
	if not hotspot_definition:
		return null
	return hotspot_definition.sequence_definition


func _ensure_sequence_definition() -> ANginHotspotSequenceDefinition:
	if not hotspot_definition:
		return null
	if hotspot_definition.sequence_definition:
		return hotspot_definition.sequence_definition
	hotspot_definition.sequence_definition = ANginHotspotSequenceDefinition.new()
	return hotspot_definition.sequence_definition


func _load() -> void:
	_is_loading = true
	if not hotspot_definition:
		if collapsible_steps:
			collapsible_steps.visible = true
		_clear_steps()
		_set_empty_steps_label_visibility(true)
		if button_add_step:
			button_add_step.disabled = true
		_is_loading = false
		return

	if button_add_step:
		button_add_step.disabled = false
	if collapsible_steps:
		collapsible_steps.visible = true

	var sequence_definition: ANginHotspotSequenceDefinition = _get_sequence_definition()
	if sequence_definition:
		_load_steps(sequence_definition.steps)
	else:
		_load_steps([])

	_is_loading = false


func _load_steps(steps: Array[ANginHotspotSequenceStepDefinition]) -> void:
	_clear_steps()
	for step_definition: ANginHotspotSequenceStepDefinition in steps:
		_add_step_control(step_definition)
	_update_step_controls()
	_set_empty_steps_label_visibility(steps.is_empty())


func _clear_steps() -> void:
	if not steps_container:
		return
	ANginUtilities.free_children_of(steps_container)


func _add_step_control(step_definition: ANginHotspotSequenceStepDefinition) -> void:
	if not steps_container:
		return
	var step_control: ANginHotspotSequenceStep = ANginUtilities.scene(ANginHotspotSequenceStep)
	steps_container.add_child(step_control)
	step_control.step_definition = step_definition
	step_control.remove_requested.connect(_on_step_remove_requested)
	step_control.move_up_requested.connect(_on_step_move_up_requested)
	step_control.move_down_requested.connect(_on_step_move_down_requested)
	step_control.changed.connect(_on_step_changed)


func _update_step_controls() -> void:
	if not steps_container:
		return
	var controls: Array[Node] = steps_container.get_children()
	var total: int = controls.size()
	for index: int in total:
		var step_control: Node = controls[index]
		if not step_control is ANginHotspotSequenceStep:
			continue
		var typed_step_control: ANginHotspotSequenceStep = step_control as ANginHotspotSequenceStep
		typed_step_control.step_index = index
		typed_step_control.set_reorder_state(index > 0, index < total - 1)


func _set_empty_steps_label_visibility(is_empty: bool) -> void:
	if label_empty_steps:
		label_empty_steps.visible = is_empty


func _save_hotspot() -> void:
	if not hotspot_definition:
		return
	ANginUtilities.save(hotspot_definition)
	if ANgin.ChapterManager and ANgin.ChapterManager.current:
		ANginUtilities.save(ANgin.ChapterManager.current)
	ANgin.SignalBus.editor_hotspot_inspector_item_edited.emit(hotspot_definition)


func _on_add_step_pressed() -> void:
	var sequence_definition: ANginHotspotSequenceDefinition = _ensure_sequence_definition()
	if not sequence_definition:
		return
	var step_definition: ANginHotspotSequenceStepDefinition = (
		ANginHotspotSequenceStepDefinition.new()
	)
	step_definition.resource_name = "Step %d" % [sequence_definition.steps.size() + 1]
	sequence_definition.steps.append(step_definition)
	_add_step_control(step_definition)
	_update_step_controls()
	_set_empty_steps_label_visibility(false)
	_save_hotspot()


func _on_step_remove_requested(step_control: ANginHotspotSequenceStep) -> void:
	var sequence_definition: ANginHotspotSequenceDefinition = _get_sequence_definition()
	if not sequence_definition or not steps_container:
		return
	var index: int = step_control.get_index()
	if ANginUtilities.is_out_of_bounds(sequence_definition.steps, index):
		return
	sequence_definition.steps.remove_at(index)
	steps_container.remove_child(step_control)
	step_control.queue_free()
	if sequence_definition.steps.is_empty():
		hotspot_definition.sequence_definition = null
	_update_step_controls()
	_set_empty_steps_label_visibility(true if not hotspot_definition.sequence_definition else false)
	_save_hotspot()


func _on_step_move_up_requested(step_control: ANginHotspotSequenceStep) -> void:
	_move_step(step_control, -1)


func _on_step_move_down_requested(step_control: ANginHotspotSequenceStep) -> void:
	_move_step(step_control, 1)


func _move_step(step_control: ANginHotspotSequenceStep, direction: int) -> void:
	var sequence_definition: ANginHotspotSequenceDefinition = _get_sequence_definition()
	if not sequence_definition:
		return
	var current_index: int = step_control.get_index()
	var target_index: int = current_index + direction
	if (
		ANginUtilities.is_out_of_bounds(sequence_definition.steps, current_index)
		or ANginUtilities.is_out_of_bounds(sequence_definition.steps, target_index)
	):
		return
	var temp: ANginHotspotSequenceStepDefinition = sequence_definition.steps[target_index]
	sequence_definition.steps[target_index] = sequence_definition.steps[current_index]
	sequence_definition.steps[current_index] = temp
	_load_steps(sequence_definition.steps)
	_save_hotspot()


func _on_step_changed(_step_control: ANginHotspotSequenceStep) -> void:
	if _is_loading:
		return
	_save_hotspot()
