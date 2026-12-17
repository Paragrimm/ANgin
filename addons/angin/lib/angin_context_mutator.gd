class_name ANginContextMutator
extends RefCounted


static func duplicate_root(root: Variant) -> Variant:
	if root is Dictionary or root is Array:
		return root.duplicate(true)
	return root


static func build_default_value(value_type: Variant.Type) -> Variant:
	match value_type:
		TYPE_BOOL:
			return false
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			return ""
		TYPE_ARRAY:
			return []
		TYPE_DICTIONARY:
			return {}
		_:
			return null


static func can_have_children(value: Variant) -> bool:
	return value is Dictionary or value is Array


static func get_value(root: Variant, path: Array[String]) -> Variant:
	return ANginUtilities.get_value_at_path(root, path)


static func set_value(root: Variant, path: Array[String], new_value: Variant) -> bool:
	var access := ANginUtilities.get_path_access(root, path)
	if not access["valid"]:
		return false
	if path.is_empty():
		return false
	var container: Variant = access["container"]
	var segment: String = access["segment"]
	if container is Dictionary:
		container[segment] = new_value
		return true
	if container is Array:
		var index: int = ANginContextPath.decode_array_index(segment)
		if index < 0 or index >= container.size():
			return false
		container[index] = new_value
		return true
	return false


static func add_dictionary_entry(
	root: Dictionary[String, Variant], parent_path: Array[String], key: String, value: Variant
) -> bool:
	if key.is_empty():
		return false
	var parent_value: Variant = root if parent_path.is_empty() else get_value(root, parent_path)
	if not parent_value is Dictionary:
		return false
	if parent_value.has(key):
		return false
	parent_value[key] = value
	return true


static func append_array_value(
	root: Dictionary[String, Variant], array_path: Array[String], value: Variant
) -> int:
	var array_value: Variant = get_value(root, array_path)
	if not array_value is Array:
		return -1
	array_value.append(value)
	return array_value.size() - 1


static func remove_path(root: Dictionary[String, Variant], path: Array[String]) -> bool:
	var access := ANginUtilities.get_path_access(root, path)
	if not access["valid"]:
		return false
	var container: Variant = access["container"]
	var segment: String = access["segment"]
	if container is Dictionary:
		if not container.has(segment):
			return false
		container.erase(segment)
		return true
	if container is Array:
		var index: int = ANginContextPath.decode_array_index(segment)
		if index < 0 or index >= container.size():
			return false
		container.remove_at(index)
		return true
	return false


static func rename_key(
	root: Dictionary[String, Variant], path: Array[String], new_name: String
) -> bool:
	if path.is_empty() or new_name.is_empty():
		return false
	var parent_path: Array[String] = ANginContextPath.parent(path)
	var parent_value: Variant = root if parent_path.is_empty() else get_value(root, parent_path)
	if not parent_value is Dictionary:
		return false
	var old_name: String = path[path.size() - 1]
	if old_name == new_name:
		return true
	if not parent_value.has(old_name) or parent_value.has(new_name):
		return false
	var value: Variant = parent_value[old_name]
	parent_value.erase(old_name)
	parent_value[new_name] = value
	return true


static func change_type(
	root: Dictionary[String, Variant], path: Array[String], new_type: Variant.Type
) -> Dictionary:
	var result := {
		"success": false,
	}
	var current_value: Variant = get_value(root, path)
	if current_value == null and not ANginUtilities.path_exists(root, path):
		return result
	if typeof(current_value) == new_type:
		result["success"] = true
		return result

	if new_type == TYPE_DICTIONARY:
		result["success"] = set_value(root, path, {})
		return result

	if new_type == TYPE_ARRAY:
		var array_value: Array = []
		if typeof(current_value) != TYPE_NIL:
			array_value.append(current_value)
		result["success"] = set_value(root, path, array_value)
		return result

	result["success"] = set_value(root, path, build_default_value(new_type))
	return result
