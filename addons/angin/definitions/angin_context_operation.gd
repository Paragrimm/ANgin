@tool
class_name ANginContextOperation
extends ANginDefinition

# Public, static property
@export var property_path: Array[String] = []

# Backing fields
var _value_type_index: int = 0
var _operator: int = 0
var _value: Variant = null
var _context_value_type: int = TYPE_NIL

# Properties
@export_storage var context_value_type: int:
	get:
		return _context_value_type
	set(v):
		_context_value_type = int(v)
		var allowed: Array = _get_allowed_operators_map().get(get_context_type(), [])
		if allowed.size() > 0 and not (_operator in allowed):
			_operator = allowed[0]
		notify_property_list_changed()

var value_type: int:
	get:
		return _value_type_index
	set(v):
		_value_type_index = clampi(int(v), 0, ANginOperator.TYPE_LABELS.size() - 1)
		_value = ANginOperator.coerce_value(_value, get_value_input_type())
		var allowed: Array = _get_allowed_operators_map().get(get_context_type(), [])
		if allowed.size() > 0 and not (_operator in allowed):
			_operator = allowed[0]
		notify_property_list_changed()

var operator: int:
	get:
		return _operator
	set(v):
		_operator = int(v)
		_value = ANginOperator.coerce_value(_value, get_value_input_type())
		notify_property_list_changed()

var value: Variant:
	get:
		return _value
	set(v):
		_value = v


# Virtual methods
func _get_allowed_operators_map() -> Dictionary:
	return {}


func _get_operator_labels_map() -> Dictionary:
	return {}


# Helpers
func get_selected_type() -> int:
	return ANginOperator.SUPPORTED_TYPES[_value_type_index]


func get_context_type() -> int:
	return context_value_type if context_value_type != TYPE_NIL else get_selected_type()


func get_value_input_type() -> int:
	if (
		get_context_type() == TYPE_ARRAY
		and (
			_operator
			in [
				ANginOperator.CompareExt.SIZE_EQUAL,
				ANginOperator.CompareExt.SIZE_GREATER,
				ANginOperator.CompareExt.SIZE_LESS,
			]
		)
	):
		return TYPE_INT
	return get_selected_type()


func get_hash() -> int:
	return (
		(
			str(property_path)
			+ str(_operator)
			+ str(_value)
			+ str(get_selected_type())
			+ str(get_context_type())
		)
		. hash()
	)


# Inspector
func _get_property_list() -> Array[Dictionary]:
	var list: Array[Dictionary] = []

	# value_type selector
	(
		list
		. append(
			{
				"name": "value_type",
				"type": TYPE_INT,
				"hint": PROPERTY_HINT_ENUM,
				"hint_string": ",".join(ANginOperator.TYPE_LABELS),
				"usage": PROPERTY_USAGE_DEFAULT,
			}
		)
	)

	# operator selector
	var operator_type: int = get_context_type()
	var allowed: Array = _get_allowed_operators_map().get(operator_type, [])
	var operator_hint_items: Array[String] = []
	var labels: Dictionary = _get_operator_labels_map()

	for op: int in allowed:
		var label: String = labels.get(op, "UNKNOWN")
		operator_hint_items.append("%s:%d" % [label, int(op)])

	(
		list
		. append(
			{
				"name": "operator",
				"type": TYPE_INT,
				"hint": PROPERTY_HINT_ENUM,
				"hint_string": ",".join(operator_hint_items),
				"usage": PROPERTY_USAGE_DEFAULT,
			}
		)
	)

	# value field
	(
		list
		. append(
			{
				"name": "value",
				"type": get_value_input_type(),
				"usage": PROPERTY_USAGE_DEFAULT,
			}
		)
	)

	return list
