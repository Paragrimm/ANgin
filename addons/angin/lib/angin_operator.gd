class_name ANginOperator
extends RefCounted

const SUPPORTED_TYPES: Array = [
	TYPE_BOOL,
	TYPE_INT,
	TYPE_FLOAT,
	TYPE_STRING,
]

const TYPE_LABELS: Array[String] = ["Bool", "Int", "Float", "String"]

enum CompareExt {
	HAS = 100,
	NOT_HAS = 101,
	SIZE_EQUAL = 102,
	SIZE_GREATER = 103,
	SIZE_LESS = 104,
}

# --- Requirement Operators ---

const COMPARE_LABELS := {
	OP_EQUAL: "EQUAL",
	OP_NOT_EQUAL: "NOT EQUAL",
	OP_GREATER: "GREATER THAN",
	OP_LESS: "LESSER THAN",
	OP_GREATER_EQUAL: "GREATER OR EQUAL THAN",
	OP_LESS_EQUAL: "LESSER OR EQUAL THAN",
	CompareExt.HAS: "HAS",
	CompareExt.NOT_HAS: "DOES NOT HAVE",
	CompareExt.SIZE_EQUAL: "SIZE EQUAL",
	CompareExt.SIZE_GREATER: "SIZE GREATER THAN",
	CompareExt.SIZE_LESS: "SIZE LESS THAN",
}

const ALLOWED_COMPARE := {
	TYPE_BOOL: [OP_EQUAL, OP_NOT_EQUAL],
	TYPE_STRING: [OP_EQUAL, OP_NOT_EQUAL],
	TYPE_STRING_NAME: [OP_EQUAL, OP_NOT_EQUAL],
	TYPE_INT: [OP_EQUAL, OP_NOT_EQUAL, OP_GREATER, OP_LESS, OP_GREATER_EQUAL, OP_LESS_EQUAL],
	TYPE_FLOAT: [OP_EQUAL, OP_NOT_EQUAL, OP_GREATER, OP_LESS, OP_GREATER_EQUAL, OP_LESS_EQUAL],
	TYPE_ARRAY:
	[
		CompareExt.HAS,
		CompareExt.NOT_HAS,
		CompareExt.SIZE_EQUAL,
		CompareExt.SIZE_GREATER,
		CompareExt.SIZE_LESS,
	],
}

# --- Effect Operators ---

enum Effect {
	SET = 0,
	ADD = 1,
	SUBTRACT = 2,
	MULTIPLY = 3,
	DIVIDE = 4,
	TOGGLE = 5,
	APPEND = 6,
	APPEND_UNIQUE = 7,
	REMOVE_VALUE = 8,
	CLEAR = 9,
}

const EFFECT_LABELS := {
	Effect.SET: "SET",
	Effect.ADD: "ADD",
	Effect.SUBTRACT: "SUBTRACT",
	Effect.MULTIPLY: "MULTIPLY",
	Effect.DIVIDE: "DIVIDE",
	Effect.TOGGLE: "TOGGLE",
	Effect.APPEND: "APPEND",
	Effect.APPEND_UNIQUE: "APPEND UNIQUE",
	Effect.REMOVE_VALUE: "REMOVE VALUE",
	Effect.CLEAR: "CLEAR",
}

const ALLOWED_EFFECT := {
	TYPE_BOOL: [Effect.SET, Effect.TOGGLE],
	TYPE_STRING: [Effect.SET, Effect.ADD],
	TYPE_INT: [Effect.SET, Effect.ADD, Effect.SUBTRACT, Effect.MULTIPLY, Effect.DIVIDE],
	TYPE_FLOAT: [Effect.SET, Effect.ADD, Effect.SUBTRACT, Effect.MULTIPLY, Effect.DIVIDE],
	TYPE_ARRAY: [Effect.APPEND, Effect.APPEND_UNIQUE, Effect.REMOVE_VALUE, Effect.CLEAR],
}


static func get_type_index(type: int) -> int:
	if type == TYPE_STRING_NAME:
		type = TYPE_STRING
	return SUPPORTED_TYPES.find(type)


static func coerce_value(source: Variant, target_type: int) -> Variant:
	var source_type: int = typeof(source)

	match target_type:
		TYPE_BOOL:
			return true if source else false
		TYPE_INT:
			if source_type == TYPE_NIL:
				return 0
			elif source_type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
				return int(source)
			elif source_type == TYPE_STRING:
				return int(source) if source.is_valid_int() else 0
			else:
				return 0
		TYPE_FLOAT:
			if source_type == TYPE_NIL:
				return 0.0
			elif source_type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]:
				return float(source)
			elif source_type == TYPE_STRING:
				return float(source) if source.is_valid_float() else 0.0
			else:
				return 0.0
		TYPE_STRING:
			return "" if source_type == TYPE_NIL else str(source)
		_:
			return source
