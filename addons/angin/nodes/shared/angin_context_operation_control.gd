@tool
class_name ANginContextOperationControl
extends HBoxContainer
## ANgin Context Operation Control
##
## Shared UI logic for context operations (Requirements and Effects).
## Subclasses provide allowed operators and their labels.

signal remove(control: ANginContextOperationControl, definition: ANginContextOperation)
signal changed

@export var dictionary_control: ANginDictionaryControl
@export var button_operators: OptionButton
@export var button_remove: Button
@export var dynamic_input: ANginDynamicInput
@export var deletable: bool = true

var definition: ANginContextOperation:
	set(value):
		definition = value
		if _is_ready:
			_load()


func has_definition() -> bool:
	return definition != null


var _allowed_operators: Array = []
var _is_ready: bool = false
var _is_loading: bool = false
var _selected_context_type: Variant.Type = TYPE_NIL
var _selected_array_element_type: Variant.Type = TYPE_STRING


func _ready() -> void:
	_is_ready = true
	_initialize_controls()
	if has_definition():
		_load()
	else:
		_clear_operators()


func _initialize_controls() -> void:
	# Remove
	if button_remove != null:
		button_remove.icon = ANginUtilities.get_editor_icon("Remove")
		if not button_remove.pressed.is_connected(_on_remove):
			button_remove.pressed.connect(_on_remove)
	# Operators
	if button_operators != null:
		if not button_operators.item_selected.is_connected(_on_operator_selected):
			button_operators.item_selected.connect(_on_operator_selected)
	# Input
	if dynamic_input != null:
		if not dynamic_input.changed.is_connected(_on_value_changed):
			dynamic_input.changed.connect(_on_value_changed)


func _load() -> void:
	if not _is_ready or not has_definition():
		return
	if dictionary_control == null or button_operators == null or dynamic_input == null:
		return

	button_remove.visible = deletable

	var saved_path: Array[String] = definition.property_path.duplicate()
	dictionary_control.dictionary = _get_context_dictionary()
	if not dictionary_control.selected.is_connected(_on_key_selected):
		dictionary_control.selected.connect(_on_key_selected)
	_is_loading = true
	if not saved_path.is_empty():
		dictionary_control.set_key_path(saved_path)
	_is_loading = false

	var resolved_path: Array[String] = dictionary_control.get_key_path()
	var context_value: Variant = dictionary_control.get_value_by_path()
	if resolved_path.is_empty():
		_clear_operators()
		_refresh_value_input_visibility()
		return
	if saved_path.is_empty():
		# Newly created operation: nothing has been saved yet. Guarantee the
		# resolved default selection is written to property_path before handing
		# it to _on_key_selected, which then persists the definition (issue #48).
		definition.property_path = resolved_path
		_on_key_selected(resolved_path, context_value)
		return

	var saved_value: Variant = definition.value
	_selected_context_type = typeof(context_value)
	_apply_context_value(context_value, saved_value)

	_init_operators(_selected_context_type)
	_reselect_operator()
	_refresh_value_input_visibility()


func _init_operators(value_type: Variant.Type) -> void:
	var table: Dictionary = _get_allowed_operator_table()
	if not table.has(value_type):
		_clear_operators()
		return

	var operator_list: Array = table[value_type]
	_allowed_operators = operator_list.duplicate()

	if button_operators == null:
		return

	button_operators.clear()
	for operator: Variant.Operator in _allowed_operators:
		button_operators.add_item(_resolve_operator_label(operator))
	button_operators.disabled = _allowed_operators.is_empty()


func _reselect_operator() -> void:
	if button_operators == null:
		return
	if not has_definition() or _allowed_operators.is_empty():
		button_operators.select(-1)
		return

	var index: int = _allowed_operators.find(definition.operator)
	button_operators.select(index if index >= 0 else -1)


func _clear_operators() -> void:
	_allowed_operators.clear()
	if button_operators == null:
		_refresh_value_input_visibility()
		return
	button_operators.clear()
	button_operators.disabled = true
	button_operators.select(-1)
	_refresh_value_input_visibility()


func _resolve_operator_label(operator: Variant.Operator) -> String:
	var labels: Dictionary = _get_operator_labels()
	return labels.get(operator, str(operator))


func _is_value_input_visible() -> bool:
	return true


func _refresh_value_input_visibility() -> void:
	if dynamic_input != null:
		dynamic_input.visible = (
			_is_value_input_visible() and _selected_context_type != TYPE_DICTIONARY
		)
		if dynamic_input.visible:
			dynamic_input.input_type = _get_effective_input_type()


func _get_allowed_operator_table() -> Dictionary:
	return {}


func _get_operator_labels() -> Dictionary:
	return {}


func _get_context_dictionary() -> Dictionary:
	if ANgin.ChapterManager:
		return ANgin.ChapterManager.get_context()
	return {}


func _get_type_index(value_type: Variant.Type) -> int:
	return ANginOperator.get_type_index(value_type)


func _update_definition_name() -> void:
	if definition != null:
		definition.resource_name = str(definition.get_hash())


func _save_definition() -> void:
	if definition != null:
		ANginUtilities.save(definition)
		changed.emit()


func _on_remove() -> void:
	remove.emit(self, definition)
	name = "FREED"
	queue_free()


func _on_key_selected(path: Array[String], value: Variant) -> void:
	if not has_definition() or _is_loading:
		return

	# Record the selected path unconditionally, before the type-specific early
	# return below. Otherwise a selection resolving to a nested dictionary would
	# leave property_path empty on freshly created operations (issue #48).
	definition.property_path = path

	var value_type: Variant.Type = typeof(value)
	_selected_context_type = value_type
	definition.context_value_type = value_type
	if value_type == TYPE_DICTIONARY:
		# Persist here too: the dictionary branch returns early, so without this
		# the path assigned above would never be saved.
		_update_definition_name()
		_save_definition()
		_clear_operators()
		_refresh_value_input_visibility()
		return
	_init_operators(value_type)

	if value_type == TYPE_ARRAY:
		_selected_array_element_type = _infer_array_element_type(value)
		definition.value_type = _get_type_index(_selected_array_element_type)
	else:
		definition.value_type = _get_type_index(value_type)
	_selected_array_element_type = (
		_selected_array_element_type if value_type == TYPE_ARRAY else value_type
	)
	_apply_context_value(value, definition.value if typeof(definition.value) != TYPE_NIL else value)
	definition.value = dynamic_input.value if dynamic_input != null else definition.value

	if not _allowed_operators.is_empty() and not definition.operator in _allowed_operators:
		definition.operator = _allowed_operators[0]

	_update_definition_name()
	_save_definition()
	_reselect_operator()
	_refresh_value_input_visibility()


func _on_operator_selected(index: int) -> void:
	if not has_definition() or index < 0 or index >= _allowed_operators.size():
		return

	definition.operator = _allowed_operators[index]
	_refresh_dynamic_input_value()
	_update_definition_name()
	_save_definition()
	_refresh_value_input_visibility()


func _on_value_changed(new_value: Variant, value_type: Variant.Type) -> void:
	if not has_definition():
		return

	var effective_type: Variant.Type = _get_effective_input_type()
	definition.value = ANginOperator.coerce_value(new_value, effective_type)
	definition.value_type = _get_type_index(
		_selected_array_element_type if _selected_context_type == TYPE_ARRAY else effective_type
	)
	_update_definition_name()
	_save_definition()


func _apply_context_value(context_value: Variant, saved_value: Variant) -> void:
	_selected_context_type = typeof(context_value)
	if _selected_context_type == TYPE_ARRAY:
		_selected_array_element_type = _infer_array_element_type(context_value)
	var effective_input_type: Variant.Type = _get_effective_input_type()
	if dynamic_input == null:
		return
	dynamic_input.input_type = effective_input_type
	if typeof(saved_value) != TYPE_NIL:
		dynamic_input.value = ANginOperator.coerce_value(saved_value, effective_input_type)
		return
	if _selected_context_type == TYPE_ARRAY:
		dynamic_input.value = ANginOperator.coerce_value(
			ANginContextMutator.build_default_value(effective_input_type), effective_input_type
		)
		return
	dynamic_input.value = context_value


func _refresh_dynamic_input_value() -> void:
	if dynamic_input == null:
		return
	var effective_input_type: Variant.Type = _get_effective_input_type()
	dynamic_input.input_type = effective_input_type
	dynamic_input.value = ANginOperator.coerce_value(definition.value, effective_input_type)


func _get_effective_input_type() -> Variant.Type:
	if _selected_context_type != TYPE_ARRAY:
		return _selected_context_type
	if (
		definition
		and (
			definition.operator
			in [
				ANginOperator.CompareExt.SIZE_EQUAL,
				ANginOperator.CompareExt.SIZE_GREATER,
				ANginOperator.CompareExt.SIZE_LESS,
			]
		)
	):
		return TYPE_INT
	return _selected_array_element_type


func _infer_array_element_type(array_value: Variant) -> Variant.Type:
	if not array_value is Array:
		return TYPE_STRING
	for entry: Variant in array_value:
		var entry_type: Variant.Type = typeof(entry)
		if entry_type in ANginOperator.SUPPORTED_TYPES:
			return entry_type
	if (
		definition
		and definition.value_type >= 0
		and definition.value_type < ANginOperator.SUPPORTED_TYPES.size()
	):
		return ANginOperator.SUPPORTED_TYPES[definition.value_type]
	return TYPE_STRING
