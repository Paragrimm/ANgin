@tool
class_name ANginDynamicInput
extends Control
## ANgin Dynamic Input
##
## Input that changes based on value type

signal changed(new_value: Variant, type: Variant.Type)

@export var check_box: CheckBox
@export var spin_box: SpinBox
@export var line_edit: LineEdit

var _current_value: Variant = null
var _input_enabled: bool = true

var value: Variant:
	get:
		return _current_value
	set(new_value):
		_current_value = new_value
		if input_type == TYPE_NIL:
			input_type = typeof(new_value)
		_show_input()

var input_type: Variant.Type = TYPE_NIL:
	set(new_type):
		input_type = new_type
		if _current_value != null:
			_show_input()

var input_enabled: bool:
	get:
		return _input_enabled
	set(new_value):
		_input_enabled = new_value
		_apply_enabled_state()


func _show_input() -> void:
	_set_visibility(false)
	_cleanup_signals()
	var effective_type: Variant.Type = (
		input_type if input_type != TYPE_NIL else typeof(_current_value)
	)
	match effective_type:
		TYPE_STRING, TYPE_STRING_NAME:
			line_edit.visible = true
			line_edit.text = str(_current_value)
			line_edit.editable = _input_enabled
			line_edit.text_changed.connect(_on_text_changed)
		TYPE_FLOAT, TYPE_INT:
			spin_box.visible = true
			spin_box.min_value = -1000000000.0
			spin_box.max_value = 1000000000.0
			spin_box.value = _coerce_number(_current_value)
			spin_box.step = 1.0 if effective_type == TYPE_INT else 0.01
			spin_box.rounded = effective_type == TYPE_INT
			spin_box.editable = _input_enabled
			spin_box.value_changed.connect(_on_number_changed)
		TYPE_BOOL:
			check_box.visible = true
			check_box.button_pressed = _coerce_bool(_current_value)
			check_box.disabled = not _input_enabled
			check_box.toggled.connect(_on_bool_changed)
		_:
			line_edit.visible = true
			line_edit.text = str(_current_value)
			line_edit.editable = false
	_apply_enabled_state()


func _cleanup_signals() -> void:
	if line_edit.text_changed.is_connected(_on_text_changed):
		line_edit.text_changed.disconnect(_on_text_changed)
	if spin_box.value_changed.is_connected(_on_number_changed):
		spin_box.value_changed.disconnect(_on_number_changed)
	if check_box.toggled.is_connected(_on_bool_changed):
		check_box.toggled.disconnect(_on_bool_changed)


func _set_visibility(visible: bool) -> void:
	check_box.visible = visible
	spin_box.visible = visible
	line_edit.visible = visible


func _apply_enabled_state() -> void:
	var effective_type: Variant.Type = (
		input_type if input_type != TYPE_NIL else typeof(_current_value)
	)
	check_box.disabled = not _input_enabled
	spin_box.editable = _input_enabled
	line_edit.editable = (
		_input_enabled and line_edit.visible and effective_type in [TYPE_STRING, TYPE_STRING_NAME]
	)


func _coerce_bool(input_value: Variant) -> bool:
	match typeof(input_value):
		TYPE_BOOL:
			return input_value
		TYPE_INT, TYPE_FLOAT:
			return not is_zero_approx(_coerce_number(input_value))
		TYPE_STRING, TYPE_STRING_NAME:
			var normalized: String = str(input_value).strip_edges().to_lower()
			return normalized in ["true", "1", "yes", "on"]
		_:
			return input_value != null


func _coerce_number(input_value: Variant) -> float:
	match typeof(input_value):
		TYPE_BOOL:
			return 1.0 if input_value else 0.0
		TYPE_INT:
			return input_value
		TYPE_FLOAT:
			return input_value
		TYPE_STRING, TYPE_STRING_NAME:
			return str(input_value).to_float()
		_:
			return 0.0


# Listeners


func _on_text_changed(new_text: String) -> void:
	_current_value = new_text
	changed.emit(new_text, input_type if input_type != TYPE_NIL else typeof(_current_value))


func _on_number_changed(new_value: float) -> void:
	var effective_type: Variant.Type = (
		input_type if input_type != TYPE_NIL else typeof(_current_value)
	)
	if effective_type == TYPE_INT:
		_current_value = int(round(new_value))
		changed.emit(_current_value, TYPE_INT)
		return
	_current_value = new_value
	changed.emit(_current_value, TYPE_FLOAT)


func _on_bool_changed(toggled_on: bool) -> void:
	_current_value = toggled_on
	changed.emit(toggled_on, TYPE_BOOL)
