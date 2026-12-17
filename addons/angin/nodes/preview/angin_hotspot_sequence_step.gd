@tool
class_name ANginHotspotSequenceStep
extends VBoxContainer
## ANgin Hotspot Sequence Step
##
## UI control to edit one ANginHotspotSequenceStepDefinition.

signal remove_requested(step_control: ANginHotspotSequenceStep)
signal move_up_requested(step_control: ANginHotspotSequenceStep)
signal move_down_requested(step_control: ANginHotspotSequenceStep)
signal changed(step_control: ANginHotspotSequenceStep)

@export var collapsible_container: FoldableContainer
@export var line_edit_name: LineEdit
@export var spin_wait_seconds: SpinBox
@export var check_custom_wait: CheckBox
@export var animation_selector: ANginAnimationSelector
@export var button_move_up: Button
@export var button_move_down: Button
@export var button_remove: Button
@export var effects_selector: ANginEffectsSelector

var step_definition: ANginHotspotSequenceStepDefinition:
	set(value):
		step_definition = value
		if _is_ready:
			_load()

var step_index: int = 0:
	set(value):
		step_index = value
		_update_title()

var _is_ready: bool = false
var _is_loading: bool = false


func _ready() -> void:
	_is_ready = true
	_init_buttons()
	_connect_signals()
	_load()


func set_reorder_state(can_move_up: bool, can_move_down: bool) -> void:
	if button_move_up:
		button_move_up.disabled = not can_move_up
	if button_move_down:
		button_move_down.disabled = not can_move_down


func _init_buttons() -> void:
	if button_move_up:
		button_move_up.icon = ANginUtilities.get_editor_icon("MoveUp")
	if button_move_down:
		button_move_down.icon = ANginUtilities.get_editor_icon("MoveDown")
	if button_remove:
		button_remove.icon = ANginUtilities.get_editor_icon("Remove")


func _connect_signals() -> void:
	if line_edit_name and not line_edit_name.text_changed.is_connected(_on_name_changed):
		line_edit_name.text_changed.connect(_on_name_changed)
	if (
		spin_wait_seconds
		and not spin_wait_seconds.value_changed.is_connected(_on_wait_seconds_changed)
	):
		spin_wait_seconds.value_changed.connect(_on_wait_seconds_changed)
	if check_custom_wait and not check_custom_wait.toggled.is_connected(_on_custom_wait_toggled):
		check_custom_wait.toggled.connect(_on_custom_wait_toggled)
	if animation_selector and not animation_selector.action_changed.is_connected(_on_action_changed):
		animation_selector.action_changed.connect(_on_action_changed)
	if button_move_up and not button_move_up.pressed.is_connected(_on_move_up_pressed):
		button_move_up.pressed.connect(_on_move_up_pressed)
	if button_move_down and not button_move_down.pressed.is_connected(_on_move_down_pressed):
		button_move_down.pressed.connect(_on_move_down_pressed)
	if button_remove and not button_remove.pressed.is_connected(_on_remove_pressed):
		button_remove.pressed.connect(_on_remove_pressed)
	if (
		effects_selector
		and effects_selector.button_add
		and not effects_selector.button_add.pressed.is_connected(_on_effects_changed)
	):
		effects_selector.button_add.pressed.connect(_on_effects_changed)
	if (
		effects_selector
		and effects_selector.container
		and not effects_selector.container.child_exiting_tree.is_connected(_on_effects_changed)
	):
		effects_selector.container.child_exiting_tree.connect(_on_effects_changed)


func _load() -> void:
	if not step_definition:
		return
	_is_loading = true

	if line_edit_name:
		line_edit_name.text = step_definition.resource_name
	if animation_selector:
		animation_selector.action_definition = step_definition.action_definition
		animation_selector.load()
	if check_custom_wait:
		check_custom_wait.button_pressed = step_definition.custom_wait_seconds
	if spin_wait_seconds:
		spin_wait_seconds.value = step_definition.wait_seconds
	if effects_selector:
		effects_selector.effect_definitions = step_definition.effect_definitions

	_update_title()
	_update_wait_state()
	_is_loading = false


func _update_title() -> void:
	if not collapsible_container:
		return
	var display_name: String = "Step %d" % [step_index + 1]
	if step_definition and not step_definition.resource_name.is_empty():
		display_name = "%s - %s" % [display_name, step_definition.resource_name]
	collapsible_container.title = display_name


func _update_wait_state() -> void:
	if not spin_wait_seconds or not check_custom_wait:
		return
	var has_animation: bool = animation_selector != null and animation_selector.is_configured()
	check_custom_wait.visible = has_animation
	if not has_animation:
		spin_wait_seconds.editable = true
		return
	var is_custom: bool = step_definition.custom_wait_seconds if step_definition else false
	spin_wait_seconds.editable = is_custom
	if not is_custom:
		var was_loading: bool = _is_loading
		_is_loading = true
		spin_wait_seconds.value = _get_animation_duration()
		_is_loading = was_loading


func _get_animation_duration() -> float:
	if not step_definition or not step_definition.action_definition:
		return 0.0
	var action: ANginActionDefinition = step_definition.action_definition
	if action.library_name.is_empty() or action.animation_name.is_empty():
		return 0.0
	if not ANginAction.animation_library_map.has(action.library_name):
		return 0.0
	var library: AnimationLibrary = ANginAction.animation_library_map[action.library_name]
	if not library.has_animation(action.animation_name):
		return 0.0
	return library.get_animation(action.animation_name).length


func _on_name_changed(new_text: String) -> void:
	if _is_loading or not step_definition:
		return
	step_definition.resource_name = new_text
	_update_title()
	changed.emit(self)


func _on_wait_seconds_changed(value: float) -> void:
	if _is_loading or not step_definition:
		return
	step_definition.wait_seconds = value
	changed.emit(self)


func _on_custom_wait_toggled(pressed: bool) -> void:
	if _is_loading or not step_definition:
		return
	step_definition.custom_wait_seconds = pressed
	if not pressed:
		step_definition.wait_seconds = _get_animation_duration()
	_update_wait_state()
	changed.emit(self)


func _on_action_changed() -> void:
	if _is_loading or not step_definition:
		return
	step_definition.action_definition = animation_selector.action_definition if animation_selector else null
	if not step_definition.custom_wait_seconds:
		step_definition.wait_seconds = _get_animation_duration()
	_update_wait_state()
	changed.emit(self)


func _on_effects_changed(_arg: Variant = null) -> void:
	if _is_loading or not step_definition:
		return
	changed.emit(self)


func _on_move_up_pressed() -> void:
	move_up_requested.emit(self)


func _on_move_down_pressed() -> void:
	move_down_requested.emit(self)


func _on_remove_pressed() -> void:
	remove_requested.emit(self)
