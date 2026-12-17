@tool
class_name ANginEffectDefinition
extends ANginContextOperation
## ANgin Effect Definition
##
## Defines an operation that modifies the context (e.g. setting a variable, adding gold).

const IDENTIFIER: String = "ANginEffectDefinition"

# --- Public API ---


func apply(context: Dictionary) -> void:
	if property_path.is_empty():
		return

	var old_value: Variant = _snapshot_value(
		ANginUtilities.get_value_at_path(context, property_path)
	)

	var actual_value: Variant = ANginUtilities.get_value_at_path(context, property_path)
	if actual_value is Array and operator in ANginOperator.ALLOWED_EFFECT.get(TYPE_ARRAY, []):
		_apply_array_effect(actual_value)
		_emit_runtime_context_change(
			old_value, ANginUtilities.get_value_at_path(context, property_path)
		)
		return

	# Split path into container path and target key
	var target_key: String = property_path[-1]
	var container_path: Array[String] = property_path.slice(0, -1)

	# Resolve the container dictionary
	var container: Variant = ANginUtilities.get_value_at_path(context, container_path)

	if not (container is Dictionary or container is Array):
		push_warning(
			(
				"ANginEffectDefinition: Cannot apply effect. Path '%s' does not resolve to a writable container."
				% [property_path]
			)
		)
		return

	var current_val: Variant = _read_container_value(container, target_key)
	var operand: Variant = value
	var type: int = get_selected_type()

	var new_val: Variant = _calculate_new_value(current_val, operand, type)

	_write_container_value(container, target_key, new_val)
	_emit_runtime_context_change(
		old_value, ANginUtilities.get_value_at_path(context, property_path)
	)


# --- Internal Logic ---


func _calculate_new_value(current: Variant, operand: Variant, type: int) -> Variant:
	# Ensure current value matches the expected type for the operation
	var c = ANginOperator.coerce_value(current, type)
	var o = operand
	var result: Variant = c

	match operator:
		ANginOperator.Effect.SET:
			result = o
		ANginOperator.Effect.ADD:
			result = c + o
		ANginOperator.Effect.SUBTRACT:
			result = c - o
		ANginOperator.Effect.MULTIPLY:
			result = c * o
		ANginOperator.Effect.DIVIDE:
			if typeof(o) in [TYPE_INT, TYPE_FLOAT] and is_equal_approx(float(o), 0.0):
				push_error("ANginEffectDefinition: Division by zero.")
				return c
			result = c / o
		ANginOperator.Effect.TOGGLE:
			if type != TYPE_BOOL:
				push_warning("ANginEffectDefinition: TOGGLE is only supported for bool values.")
				return c
			result = not c

	# Ensure result is cast back to the specific type (e.g. int division result might be float)
	return ANginOperator.coerce_value(result, type)


func _apply_array_effect(array_value: Array) -> void:
	var coerced_value: Variant = ANginOperator.coerce_value(value, get_selected_type())
	match operator:
		ANginOperator.Effect.APPEND:
			array_value.append(coerced_value)
		ANginOperator.Effect.APPEND_UNIQUE:
			if not _array_contains_value(array_value, coerced_value):
				array_value.append(coerced_value)
		ANginOperator.Effect.REMOVE_VALUE:
			_remove_array_value(array_value, coerced_value)
		ANginOperator.Effect.CLEAR:
			array_value.clear()


func _read_container_value(container: Variant, target_key: String) -> Variant:
	if container is Dictionary:
		return container.get(target_key)
	if container is Array:
		var index: int = ANginContextPath.decode_array_index(target_key)
		if index < 0 or index >= container.size():
			return null
		return container[index]
	return null


func _write_container_value(container: Variant, target_key: String, new_value: Variant) -> void:
	if container is Dictionary:
		container[target_key] = new_value
		return
	if container is Array:
		var index: int = ANginContextPath.decode_array_index(target_key)
		if index < 0 or index >= container.size():
			return
		container[index] = new_value


func _array_contains_value(array_value: Array, lookup_value: Variant) -> bool:
	for entry: Variant in array_value:
		if entry is Array or entry is Dictionary:
			continue
		if ANginOperator.coerce_value(entry, get_selected_type()) == lookup_value:
			return true
	return false


func _remove_array_value(array_value: Array, lookup_value: Variant) -> void:
	for index: int in range(array_value.size() - 1, -1, -1):
		var entry: Variant = array_value[index]
		if entry is Array or entry is Dictionary:
			continue
		if ANginOperator.coerce_value(entry, get_selected_type()) == lookup_value:
			array_value.remove_at(index)


func _snapshot_value(input_value: Variant) -> Variant:
	if input_value is Dictionary or input_value is Array:
		return input_value.duplicate(true)
	return input_value


func _emit_runtime_context_change(old_value: Variant, new_value: Variant) -> void:
	var next_value: Variant = _snapshot_value(new_value)
	if old_value == next_value:
		return
	ANgin.SignalBus.runtime_context_changed.emit(property_path.duplicate(), old_value, next_value)
