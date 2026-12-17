@tool
class_name ANginRequirementDefinition
extends ANginContextOperation
## ANgin Requirement Definition
##
## Defines data that's needed to properly setup an requirement.
## Now inherits from ANginContextOperation to share logic with Effects.

const IDENTIFIER: String = "ANginRequirementDefinition"

# --- Public API ---


func set_combined(
	property_path: Array[String] = [],
	value_type: Variant.Type = TYPE_BOOL,
	operator: Variant.Operator = OP_EQUAL,
	value: Variant = null
) -> void:
	self.property_path = property_path
	# Convert Variant.Type to our internal index
	self.value_type = ANginOperator.get_type_index(value_type)
	self.operator = operator
	self.value = value


## Evaluate the requirement against a nested dictionary ('context').
func check(context: Dictionary) -> bool:
	var actual: Variant = ANginUtilities.get_value_at_path(context, property_path)
	var expected: Variant = value
	var current_type: int = get_selected_type()
	ANginLog.info([actual], 4)
	ANginLog.info([expected], 4)
	ANginLog.info([current_type], 4)

	if actual == null:
		# Missing value cannot satisfy comparisons
		return false

	if actual is Array and operator in ANginOperator.ALLOWED_COMPARE.get(TYPE_ARRAY, []):
		return _compare_array(actual, operator, expected)

	match current_type:
		TYPE_BOOL:
			return _compare_bool(_bool(actual), operator, _bool(expected))
		TYPE_STRING:
			return _compare_string(str(actual), operator, str(expected))
		TYPE_INT, TYPE_FLOAT:
			return _compare_number(float(actual), operator, float(expected))
		_:
			return false


# --- Helper ---


func _bool(value: bool) -> bool:
	return true if value else false


# --- Comparison Logic ---


func _compare_bool(a: bool, op: int, b: bool) -> bool:
	match op:
		OP_EQUAL:
			return a == b
		OP_NOT_EQUAL:
			return a != b
		_:
			return false


func _compare_string(a: String, op: int, b: String) -> bool:
	match op:
		OP_EQUAL:
			return a == b
		OP_NOT_EQUAL:
			return a != b
		_:
			return false


func _compare_number(a: float, op: int, b: float) -> bool:
	match op:
		OP_EQUAL:
			return is_equal_approx(a, b)
		OP_NOT_EQUAL:
			return not is_equal_approx(a, b)
		OP_GREATER:
			return a > b
		OP_LESS:
			return a < b
		OP_GREATER_EQUAL:
			return a >= b or is_equal_approx(a, b)
		OP_LESS_EQUAL:
			return a <= b or is_equal_approx(a, b)
		_:
			return false


func _compare_array(actual: Variant, op: int, expected: Variant) -> bool:
	if not actual is Array:
		return false
	var array_value: Array = actual
	match op:
		ANginOperator.CompareExt.HAS:
			return _array_contains(array_value, expected)
		ANginOperator.CompareExt.NOT_HAS:
			return not _array_contains(array_value, expected)
		ANginOperator.CompareExt.SIZE_EQUAL:
			return array_value.size() == int(expected)
		ANginOperator.CompareExt.SIZE_GREATER:
			return array_value.size() > int(expected)
		ANginOperator.CompareExt.SIZE_LESS:
			return array_value.size() < int(expected)
		_:
			return false


func _array_contains(array_value: Array, expected: Variant) -> bool:
	var selected_type: int = get_selected_type()
	var coerced_expected: Variant = ANginOperator.coerce_value(expected, selected_type)
	for entry: Variant in array_value:
		var entry_type: int = typeof(entry)
		if entry_type in [TYPE_ARRAY, TYPE_DICTIONARY]:
			continue
		if ANginOperator.coerce_value(entry, selected_type) == coerced_expected:
			return true
	return false
